#!/bin/sh
# Started by watchdog.sh instead of the program: loads the add-on, or nothing if it keeps failing.
M=/data/mods
APP=/qingping/bin/QingSnow2App

# three starts in a row that did not live two minutes: factory behaviour until reinstalled
fails=$(cat $M/fails 2>/dev/null)
case $fails in
''|*[!0-9]*) fails=0 ;;
esac
if [ -e $M/disabled ] || [ "$fails" -ge 3 ]; then
    exec $APP "$@"
fi
echo $((fails + 1)) > $M/fails
sync
(sleep 120; grep -q QingSnow2App /proc/$$/cmdline 2>/dev/null && echo 0 > $M/fails) </dev/null >/dev/null 2>&1 &

# the charge limit helper writes to the charger chip: only on the firmware it was made for
if [ "$(wc -c < $APP)" -eq 5852584 ] && ! pgrep -f "^sh $M/battery.sh" >/dev/null; then
    setsid sh $M/battery.sh </dev/null >/dev/null 2>&1 &
fi

export LD_PRELOAD=$M/libqpmods.so
exec $APP "$@"
