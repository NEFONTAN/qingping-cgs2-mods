#!/bin/sh
# Updates of the add-on from its releases on GitHub. The screens ask in /tmp/qp_update.want ("check" or
# "install"), the answer is in /tmp/qp_update_status. Nothing is asked of the internet without that.
M=${QP_DIR:-/data/mods}
NEW=$M.new
OLD=$M.prev
APP=/qingping/bin/QingSnow2App
WANT=/tmp/qp_update.want
SAY=/tmp/qp_update_status
GET=/tmp/qp_update
BASE=${QP_BASE:-https://github.com/NEFONTAN/qingping-cgs2-mods/releases/latest/download}

say() { echo "$*" > $SAY.new && mv $SAY.new $SAY; }
fail() { say "error $*"; rm -rf $GET.tar.gz $GET.sig $GET.txt $NEW; exit 1; }
# a release is under a megabyte: a much larger answer is not taken, /tmp is memory
fetch() { curl -sSfL -m 90 --max-filesize 8388608 -o "$2" "$BASE/$1" 2>/dev/null; }
line() { sed -n "s/^$1=//p" "$2" 2>/dev/null | head -n 1; }

# whether version $1 is later than $2
newer() {
    awk -v a="$1" -v b="$2" 'BEGIN { split(a, x, "."); split(b, y, ".")
        for (i = 1; i <= 4; i++) if (x[i] + 0 != y[i] + 0) exit !(x[i] + 0 > y[i] + 0)
        exit 1 }'
}

check() {
    say checking
    fetch addon.txt $GET.txt || fail download
    latest=$(line version $GET.txt)
    case $latest in
    ''|*[!0-9.]*) fail download ;;
    esac
    if newer "$latest" "$(cat $M/VERSION 2>/dev/null)"; then say "new $latest"; else say "latest $latest"; fi
}

# An update takes about 3 MB of /data and 12 MB of memory. It starts only with room to spare: the factory's watchdog
# kills the screens' program when "free" memory falls under 45 MB
room() {
    [ "$(df -k ${M%/*} | awk 'END { print $(NF - 2) }')" -ge 20480 ] || return 1
    free=$(sed -n 's/^MemFree: *\([0-9]*\).*/\1/p' /proc/meminfo)
    if [ "$free" -lt 71680 ]; then # the cache of files counts against "free" and is given back when asked
        sync
        echo 3 2>/dev/null > /proc/sys/vm/drop_caches
        free=$(sed -n 's/^MemFree: *\([0-9]*\).*/\1/p' /proc/meminfo)
    fi
    [ "$free" -ge 71680 ]
}

install() {
    # a device that dies halfway would be left without the add-on
    [ "$(cat /sys/class/power_supply/ac/online)" = 1 ] || [ "$(cat /sys/class/power_supply/battery/capacity)" -ge 20 ] \
        || fail battery
    room || fail memory
    say downloading
    chmod +x $M/qpbuild 2>/dev/null # every boot takes the right to run from all files in /data
    [ -x $M/qpbuild ] || fail setup
    fetch addon.tar.gz $GET.tar.gz || fail download
    fetch addon.sig $GET.sig || fail download
    # signed by the releases' key, or nothing of it is even unpacked
    $M/qpbuild verify $GET.tar.gz $GET.sig 2>/dev/null || fail signature
    say building
    rm -rf $NEW && mkdir -p $NEW && gzip -dc $GET.tar.gz | tar xf - -C $NEW || fail unpack # its tar has no -z
    grep -q "^firmware=$(sha256sum $APP | cut -d' ' -f1)$" $NEW/addon.txt || fail firmware
    # a signed release can still be an old one, sent again
    newer "$(line version $NEW/addon.txt)" "$(cat $M/VERSION 2>/dev/null)" || fail old
    chmod +x $NEW/qpbuild $NEW/qpmeter
    $NEW/qpbuild $APP $NEW $NEW/screens.bin >/dev/null 2>&1 || fail build
    for script in $NEW/*.sh; do
        sh -n "$script" || fail script
    done
    cp $M/run.sh $NEW/run.sh || fail swap # the launcher stays as it was installed
    line version $NEW/addon.txt > $NEW/VERSION || fail swap
    rm -rf $NEW/patches $NEW/qml $NEW/translations.tsv $NEW/addon.txt
    echo 0 > $NEW/fails || fail swap
    touch $NEW/fresh || fail swap # run.sh goes back to the one before if this one does not come up
    rm -rf $OLD && mv $M $OLD || fail swap
    mv $NEW $M || { mv $OLD $M; fail swap; }
    rm -f $GET.tar.gz $GET.sig $GET.txt
    sync
    say restart
    sleep 3
    [ -n "$QP_DRY" ] || reboot
}

case $1 in # for a look by hand or a test
check) check; exit ;;
install) install; exit ;;
esac
# a second of waiting for a line that never comes: "sleep" is a program to be started, every second of the day
TICK=/tmp/qp_update.tick
rm -f $TICK
mkfifo $TICK && exec 4<>$TICK || TICK=
second() { if [ -n "$TICK" ]; then read -r -t 1 _ <&4; else sleep 1; fi; }
while true; do
    if [ -s $WANT ]; then
        want=$(cat $WANT)
        rm -f $WANT
        case $want in
        check) (check) ;;
        install) (install) ;;
        esac
    fi
    second
done
