#!/bin/sh
# Charge limit (chargeMode in /data/etc/mods.ini): 80, anything else = factory.
# State for the "Battery" page in /tmp/qp_battery: charging, paused, full or battery.
# RK817, i2c 0-0020. 0xE4: 0xa0 charging on, 0x20 off (the cable feeds the device). 0xE6: 0x40 cable input.
B=/sys/class/power_supply/battery
AC=/sys/class/power_supply/ac/online
STATE=/tmp/qp_battery
INI=/data/etc/mods.ini

# the screen shows 100 - (100 - chip) / 0.8, so its 80 % is 84 at the chip and its 75 % is 80
STOP_AT=84
RESUME_AT=80

mode() { sed -n 's/^chargeMode=\([0-9]*\).*/\1/p' $INI 2>/dev/null | head -n 1; }
set_reg() { [ "$(i2cget -f -y 0 0x20 $1)" = "$2" ] || i2cset -f -y 0 0x20 $1 $2; }
# the charger does not restart by itself: cycle the cable input, as a replug would
kick() {
    [ "$(cat $AC)" = 1 ] || return 0
    i2cset -f -y 0 0x20 0xe6 0x00
    sleep 0.5
    i2cset -f -y 0 0x20 0xe6 0x40
}
on() {
    was=$(i2cget -f -y 0 0x20 0xe4)
    set_reg 0xe6 0x40
    set_reg 0xe4 0xa0
    [ "$was" != 0x20 ] || kick
}
noted=
note() {
    if [ "$(cat $AC)" != 1 ]; then
        now=battery
    else
        case $(( ($(i2cget -f -y 0 0x20 0xeb) & 0x70) >> 4 )) in
        0) now=paused ;;
        4) now=full ;;
        *) now=charging ;;
        esac
    fi
    [ "$now" = "$noted" ] || { echo $now > $STATE; noted=$now; }
}

trap 'on; exit 0' INT TERM HUP
state=charge

note
# after a boot with the cable in, charging does not start until a replug
sleep 20 & wait $! # waited for this way, a signal is heard at once
if [ $(( $(i2cget -f -y 0 0x20 0xeb) & 0x70 )) = 0 ] && [ "$(cat $B/capacity)" -lt 90 ] && [ "$(mode)" != 80 ]; then
    kick
fi
while true; do
    cap=$(cat $B/capacity)
    case "$(mode)" in
    80)
        if [ "$(cat $AC)" != 1 ]; then
            state=charge
            on
        else
            [ "$cap" -ge $STOP_AT ] && state=rest
            [ "$cap" -le $RESUME_AT ] && state=charge
            if [ $state = rest ]; then
                set_reg 0xe6 0x40
                set_reg 0xe4 0x20
            else
                on
            fi
        fi
        ;;
    *)
        state=charge
        on
        ;;
    esac
    note
    sleep 30 & wait $! # the charge moves by a percent in minutes
done
