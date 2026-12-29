#!/bin/sh
# Started by watchdog.sh instead of the program: loads the add-on, or nothing if it keeps failing.
M=/data/mods
APP=/qingping/bin/QingSnow2App

# where the charge limit helper is not going to run, what it set in the charger must not stay behind: its pause,
# its lower voltage, the "charging off" of version 1.3
charger_back() {
    ours=
    [ "$(i2cget -f -y 0 0x20 0xe9 2>/dev/null)" != 0x10 ] || { i2cset -f -y 0 0x20 0xe9 0xff; ours=1; }
    case $(i2cget -f -y 0 0x20 0xe4 2>/dev/null) in
    0x20|0x80) i2cset -f -y 0 0x20 0xe4 0xa0; ours=1 ;;
    esac
    [ -n "$ours" ] || return 0
    i2cset -f -y 0 0x20 0xe6 0x00 # the charger starts again only after it is switched off and on
    sleep 0.5
    i2cset -f -y 0 0x20 0xe6 0x40
}
helpers_off() {
    for helper in battery radio update clap; do
        pkill -f "^sh $M/$helper.sh" 2>/dev/null
    done
    sleep 2 # they put things back before they go
}

# three starts in a row that did not live two minutes: factory behaviour until reinstalled
fails=$(cat $M/fails 2>/dev/null)
case $fails in
''|*[!0-9]*) fails=0 ;;
esac
# an update over the air that did not come up: back to the version before it ("fresh" marks an untried one)
if [ "$fails" -ge 3 ] && [ -e $M/fresh ] && [ -d $M.prev ]; then
    helpers_off # the ones of the version before are to start
    rm -rf $M.bad
    mv $M $M.bad && mv $M.prev $M && echo 0 > $M/fails && fails=0
fi
if [ -e $M/disabled ] || [ "$fails" -ge 3 ]; then
    helpers_off
    charger_back
    exec $APP "$@"
fi
echo $((fails + 1)) > $M/fails
sync
# two minutes later: the program is alive. A fresh update must also have brought our screens up (they write
# the radio's file at once), or the device goes back to the version before
(
    sleep 120
    grep -q QingSnow2App /proc/$$/cmdline 2>/dev/null || exit
    if [ ! -e $M/fresh ]; then
        echo 0 > $M/fails
    elif [ -e /tmp/qp_radio.ini ]; then
        echo 0 > $M/fails
        rm -f $M/fresh
    else
        echo 3 > $M/fails
        sync
        reboot
    fi
) </dev/null >/dev/null 2>&1 &

# the charge limit helper writes to the charger chip: only on the firmware it was made for
# and only with the screens made for it (their mark), or there would be no page to turn the limit off
case "$(wc -c < $APP | tr -d ' ') $(dd if=$M/screens.bin bs=4 count=1 2>/dev/null)" in
'5852584 QPM1'|'5995864 QPM2') mine=1 ;;
*) mine= ;;
esac
if [ -z "$mine" ]; then
    charger_back
elif ! pgrep -f "^sh $M/battery.sh" >/dev/null; then
    setsid sh $M/battery.sh </dev/null >/dev/null 2>&1 &
fi
# internet radio and updates of the add-on: each waits for the screens to ask
for helper in radio update; do
    if [ -f $M/$helper.sh ] && ! pgrep -f "^sh $M/$helper.sh" >/dev/null; then
        setsid sh $M/$helper.sh </dev/null >/dev/null 2>&1 &
    fi
done

rm -f /tmp/qp_radio.ini # the screens write it anew: that is how the check above knows they came up
export LD_PRELOAD=$M/libqpmods.so
exec $APP "$@"
