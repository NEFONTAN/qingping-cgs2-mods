#!/bin/sh
# Charge limit (chargeMode in /data/etc/mods.ini): 80 percent on the screen, anything else = factory.
# As phones and laptops do it: charged as usual up to the limit, then the charger is paused and the device runs from
# the cable, and it charges again five percent below.
# The pause is the chip's own, of its battery temperature guard: it waits while the sensor is out of the range set in
# 0xE8 (hot) and 0xE9 (cold). The factory leaves the range wide open (0x00, 0xff); with 0xE9 below what the sensor
# says the charger waits, and the battery stays connected: a cable pulled out changes nothing.
# The device's count of a worn battery lags far behind it: full, it was seen at half. So with a limit the charger also
# ends at a lower voltage, 4.10 V; the count then runs up to the limit by itself.
# 0xE4 bit 7 is the chip's power path, the switch to the battery: never clear it. With it off the device dies
# the moment the cable is pulled (version 1.3 did that for its "80 %").
# State for the "Battery" page in /tmp/qp_battery: charging, paused, full or battery.
# RK817, i2c 0-0020. 0xE4: 0xa0 up to 4.20 V, 0x80 up to 4.10 V. 0xE6: bit 6 the charger.
# 0xEB: bits 6:4 what it does: 0 off, 3 charging, 4 done, 6 the temperature guard waits.
# Files are read by the shell itself: this runs all day, and every "cat" is a program to be started.
M=${0%/*}
B=/sys/class/power_supply
STATE=/tmp/qp_battery
INI=/data/etc/mods.ini
HOLD=$M/battery.hold      # there while at the limit: a restart in between is no reason to charge
FREE=/tmp/qp_battery.free # the screens write it before a firmware update: no limit until the restart

get() { v=; read -r v 2>/dev/null < $1; } # the first line of a file, into v
reg() { i2cget -f -y 0 0x20 $1 2>/dev/null; }
put() { i2cset -f -y 0 0x20 $1 $2; }
mode() { # chargeMode, into limit: 80 or 0, and the voltage that goes with it
    limit=0
    while IFS='=' read -r key value; do
        case $key in
        chargeMode) [ "$value" != 80 ] || limit=80; break ;;
        esac
    done 2>/dev/null < $INI
    [ ! -e $FREE ] || limit=0
    if [ $limit = 80 ]; then volts=0x80; else volts=0xa0; fi
}
look() { # what the battery and the charger say; an answer that did not come changes nothing
    get $B/battery/capacity
    case $v in ''|*[!0-9]*) ;; *) cap=$v ;; esac
    get $B/ac/online; on=$v
    [ "$on" = 1 ] || { get $B/usb/online; on=$v; } # a computer's port
    v=$(reg 0xeb)
    case $v in 0x??) state=$(( ($v & 0x70) >> 4 )) ;; esac
}
# the charger does not start by itself after a boot, a pause or "done": off and on again
kick() {
    [ "$on" = 1 ] || return 0
    put 0xe6 0x00
    sleep 0.5
    put 0xe6 0x40
}
lift() { # the pause ends
    [ "$(reg 0xe9)" != 0xff ] || return 0
    put 0xe9 0xff
    kick
}
# the charger's settings: the factory's but for the voltage; version 1.3 of this helper changed more
setup() {
    was="$(reg 0xe4) $(reg 0xe6)"
    [ "$was" != "$volts 0x40" ] || return 0
    put 0xe6 0x40
    put 0xe4 $volts
    [ $hold = 1 ] || kick
}
decide() { # the chip's percent is 100 - (100 - screen) * 0.8: 84 for the limit, 80 for five percent below it
    if [ $cap = 84 ]; then there=$(( there + 1 )); else there=0; fi
    before=$hold
    if [ $limit = 0 ]; then
        hold=0
    elif [ $cap -gt 84 ] || [ $there -ge 12 ]; then
        hold=1
    elif [ $cap -le 80 ]; then
        hold=0
    fi
    if [ $hold != $before ]; then
        if [ $hold = 1 ]; then echo 1 > $HOLD; else rm -f $HOLD; fi
    fi
    # A pause nobody is left to end would leave the battery empty for good. So there is none without a cable, and none
    # unless the program runs well: run.sh counts each start in "fails" and writes 0 there two minutes later.
    get $M/fails
    if [ $hold = 1 ] && [ "$on" = 1 ] && [ "${v:-0}" = 0 ] && [ ! -e $M/disabled ]; then
        [ "$(reg 0xe9)" = 0x10 ] || put 0xe9 0x10
    else
        lift
    fi
}
note() {
    if [ "$on" != 1 ]; then
        say=battery
    else
        case $state in
        0|6) say=paused ;;
        4) say=full ;;
        *) say=charging ;;
        esac
    fi
    [ "$say" = "$noted" ] || { echo $say > $STATE; noted=$say; }
}

# Told to end, mostly by a restart: the pause goes, and nothing is charged meanwhile. Where the helper does not come
# back, run.sh and the uninstaller put the voltage back too.
trap 'put 0xe9 0xff; exit 0' INT TERM HUP

cap=0
state=0
noted=
hold=0  # 1: at the limit, nothing more goes in until the level is five percent below
there=0 # looks in a row with the level right at the limit: two minutes of it, for the screen to say 80 and not 79
look
note
# after a boot with the cable in, charging does not start until a replug
sleep 20 & wait $! # waited for this way, a signal is heard at once
look
mode
[ ! -e $HOLD ] || [ $limit = 0 ] || hold=1
[ $hold = 1 ] || lift
setup
had=$limit
case $state in 0|4|6) [ $hold = 1 ] || [ $cap -ge 95 ] || kick ;; esac
rounds=0
while true; do
    mode
    rounds=$(( rounds + 1 ))
    [ $limit = $had ] && [ $((rounds % 30)) != 0 ] || setup
    had=$limit
    look
    decide
    note
    sleep 10 & wait $! # the charge moves by a percent in minutes
done
