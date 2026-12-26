#!/bin/sh
# Internet radio. The screens say what to play in /tmp/qp_radio.ini (url and volume 0..100, no url = silence),
# this plays it with the device's own mpg123 and answers in /tmp/qp_radio_status: "off", "wait",
# "play" or "error". The sound goes through qpmeter, which writes how loud it is for the bars on the screen.
# /tmp/qp_radio.want asks the catalogue of stations a question, the answer comes to /tmp/qp_radio_list.
# While the device sounds (an alarm, a warning) the radio is silent and comes back by itself.
# /tmp is empty after a reboot: nothing plays by itself.
ASK=/tmp/qp_radio.ini
SAY=/tmp/qp_radio_status
OUT=/tmp/qp_radio.out
CMD=/tmp/qp_radio.cmd
PCM=/tmp/qp_radio.pcm
LEVELS=/tmp/qp_radio_levels
RING=/tmp/qp_radio.ring # what is being played, for the ear that listens for claps through it
WANT=/tmp/qp_radio.want
LIST=/tmp/qp_radio_list
METER=${0%/*}/qpmeter
APLAY="aplay -q -t raw -f S16_LE -r 48000 -c 2 --buffer-time=150000 -" # the output's own rate: nothing to convert

pid=
url=
volume=40
said=
silent=0 # seconds without sound
got=     # processor time the player had used a second ago
tries=0
held=0   # looks to wait after the device took the output for a sound of its own

say() {
    [ "$1" = "$said" ] && return
    said=$1
    printf '%s\n' "$1" > $SAY
}
stop() {
    [ -n "$pid" ] || return 0
    kill -9 $pid 2>/dev/null # waiting for a dead server it ignores a polite request
    killall -9 qpmeter 2>/dev/null
    pkill -9 -f "^$APLAY" 2>/dev/null # what it still holds must not play on
    wait $pid 2>/dev/null
    pid=
    exec 3>&-
    rm -f $LEVELS $RING
}
start() {
    rm -f $CMD $PCM
    mkfifo $CMD $PCM
    exec 3<>$CMD
    : > $OUT
    chmod +x $METER # at every boot the firmware takes this right from everything in /data
    ($METER $LEVELS $RING <$PCM | $APLAY) >/dev/null 2>&1 &
    mpg123 -R --remote-err -s -r 48000 --stereo <&3 >$PCM 2>$OUT &
    pid=$!
    echo SILENCE >&3 # no line for every frame
    echo "VOLUME $volume" >&3
    echo "LOAD $url" >&3
    silent=0
    got=
}
asked() {
    new_url=
    new_volume=40
    [ -f $ASK ] || return 0
    while IFS='=' read -r key value; do
        value=${value%\"}
        value=${value#\"}
        case $key in
        url) new_url=$value ;;
        volume) new_volume=$value ;;
        esac
    done < $ASK
}
idle() { # nobody holds the sound output
    read -r state 2>/dev/null </proc/asound/card0/pcm0p/sub0/status && [ "$state" = closed ]
}
watch() {
    # the output takes one program: a sound of the device stops our player, the radio waits for it to end
    if ! pgrep -f "^$APLAY" >/dev/null; then
        stop
        say wait
        held=10
        return
    fi
    before=$got
    got=
    if read -r line 2>/dev/null </proc/$pid/stat; then
        set -- $line
        got=$((${14} + ${15}))
    fi
    # playing, and it has worked since the last look: a stalled stream still says it plays, but decodes nothing
    if [ "$(sed -n 's/^@P \([0-9]\)$/\1/p' $OUT | tail -n 1)" = 2 ] && [ -n "$got" ] && [ "$got" != "$before" ]; then
        silent=0
        tries=0
        say play
        return
    fi
    silent=$((silent + 1))
    [ $silent -lt 10 ] && return
    # ten seconds without sound: the stream dropped or never came
    tries=$((tries + 1))
    stop
    if [ $tries -le 5 ]; then
        say wait
        start
    else
        say error
    fi
}

# The open catalogue radio-browser.info: the country's MP3 stations that answer the question ($1: order, tag).
# Some providers let only about 30 KB through one connection to it, so 150 stations at a time, each with its own.
fetch() {
    h=all.api.radio-browser.info
    q="http://$h/m3u/stations/search?countrycode=RU&codec=MP3&hidebroken=true&$1"
    # one server for all the pages: the catalogue's servers order equally heard stations differently
    ip=$(curl -sS -m 12 -o /dev/null -w '%{remote_ip}' http://$h/json/stats 2>/dev/null)
    new=$LIST.new$2
    page=$LIST.page$2
    : > $new
    i=0
    bad=0
    end=
    # /tmp is memory and the servers are strangers: no page and no list grows past what it should be
    while [ $i -lt 20 ] && [ $bad -le 3 ] && [ $(wc -c < $new) -lt 1500000 ]; do
        { curl -sS -m 12 -A cgs2-radio/1 ${ip:+--resolve $h:80:$ip} "$q&limit=150&offset=$((i * 150))" 2>/dev/null
          echo $? > $page.code; } | head -c 300000 > $page
        if [ "$(cat $page.code)" != 0 ]; then
            bad=$((bad + 1))
        elif grep -q '#EXTINF' $page; then
            cat $page >> $new
            echo >> $new
            i=$((i + 1))
        else
            end=1
            break
        fi
    done
    [ -n "$end" ] || [ $(wc -c < $new) -ge 1500000 ] || echo '#FAILED' >> $new
    printf '#END %s\n' "$1" >> $new
    mv $new $LIST
    rm -f $page $page.code
}

trap 'stop; exit 0' INT TERM HUP
# a second of waiting for a line that never comes: "sleep" is a program to be started, every second of the day
TICK=/tmp/qp_radio.tick
rm -f $TICK
mkfifo $TICK && exec 4<>$TICK || TICK=
second() { if [ -n "$TICK" ]; then read -r -t 1 _ <&4; else sleep 1; fi; }
say off
# the clap listener is started from here: the launcher of a device set up earlier does not know of it
CLAP=${0%/*}/clap.sh
[ -f $CLAP ] && ! pgrep -f "^sh $CLAP" >/dev/null && setsid sh $CLAP analyze_noise.sh </dev/null >/dev/null 2>&1 &
beat=0
turn=0
fetcher=
quick=0 # looks left at the quicker pace: questions to the catalogue come in a row
while true; do
    asked
    if [ "$new_url" != "$url" ]; then
        stop
        url=$new_url
        volume=$new_volume
        tries=0
        if [ -n "$url" ]; then
            say wait
            start
        else
            say off
        fi
    elif [ -n "$pid" ]; then
        if [ "$new_volume" != "$volume" ]; then
            volume=$new_volume
            echo "VOLUME $volume" >&3
        fi
        beat=$((beat + 1))
        if [ $beat -ge 5 ]; then
            beat=0
            watch # once a second
        fi
    elif [ -n "$url" ] && [ "$said" = wait ]; then # put aside: back when the output is free
        volume=$new_volume
        if [ $held -gt 0 ]; then
            held=$((held - 1))
        elif idle; then
            start
        fi
    fi
    if [ -s $WANT ]; then
        question=$(cat $WANT)
        rm -f $WANT
        [ -z "$fetcher" ] || kill $fetcher 2>/dev/null # the earlier question is not waited for any more
        rm -f $LIST.new* $LIST.page*
        turn=$((turn + 1))
        fetch "$question" $turn &
        fetcher=$!
        quick=50
    fi
    # a tap is heard at once while it plays; silent, a second is soon enough and costs less
    if [ -n "$url" ] || [ $quick -gt 0 ]; then
        sleep 0.2
        quick=$((quick - 1))
    else
        second
    fi
done
