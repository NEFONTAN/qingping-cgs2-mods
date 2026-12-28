#!/bin/sh
# The microphone's one listener, "sh clap.sh analyze_noise.sh": qpclap hears two claps, and three, while the screens
# ask for it in /tmp/qp_clap.ini and counts them in /tmp/qp_clap; all the time it also measures the noise in place of
# the factory's analyze_noise.sh, which starts ten programs a second for that. watchdog.sh of the factory looks for
# that name among the processes and starts its own where there is none: so it does if this one gives up.
# Nothing is recorded. It sleeps until its listener ends.
ASK=/tmp/qp_clap.ini
SAY=/tmp/qp_clap
SOUND=/tmp/qp_mic
RADIO=/tmp/qp_radio.ring # what the radio plays: heard through (qpmeter writes it)
NOISE=/data/etc/tmp
EARS=${0%/*}/qpclap
mic=
ear=

stop() {
    [ -z "$mic$ear" ] || kill $mic $ear 2>/dev/null
    rm -f $SAY $SOUND
}
seconds() { read -r up _ < /proc/uptime; echo ${up%.*}; }

trap 'stop; exit 0' INT TERM HUP
# its two numbers are written every second: into memory, not into the flash
grep -q " $(readlink -f $NOISE) tmpfs" /proc/mounts || { mkdir -p $NOISE; mount -t tmpfs -o size=64k noise $NOISE; } 2>/dev/null
chmod +x $EARS # at every boot the firmware takes this right from everything in /data
# At boot the factory's watchdog sees no meter, starts the program, and only then starts its own: that may be after
# the look below. Looked for twice more, or the two of them would measure and heat the device until the next restart
(sleep 20; pkill -f '^/bin/sh /qingping/bin/analyze_noise.sh'; sleep 100; pkill -f '^/bin/sh /qingping/bin/analyze_noise.sh') >/dev/null 2>&1 &
short=0
while [ $short -lt 5 ]; do # five times in a row it did not live a minute: the factory's meter had better do it
    pkill -f '^/bin/sh /qingping/bin/analyze_noise.sh' 2>/dev/null
    rm -f $SOUND
    mkfifo $SOUND || break
    begin=$(seconds)
    # the microphone itself, at its own rate and not amplified: nothing to convert, and loud sounds are not cut
    arecord -q -D dsnooper -r 48000 -c 4 -f S16_LE -t raw --buffer-time=200000 > $SOUND 2>/dev/null &
    mic=$!
    $EARS $ASK $SAY $NOISE $RADIO < $SOUND >/dev/null 2>&1 &
    ear=$!
    wait $ear
    stop
    if [ $(($(seconds) - begin)) -ge 60 ]; then short=0; else short=$((short + 1)); fi
    sleep 3
done
