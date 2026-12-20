#!/usr/bin/env bash
# External monitor brightness over DDC/CI, talking to the monitor directly with
# i2ctransfer (ddcutil 3 does not detect monitors on the NVIDIA proprietary driver).
#   ddc-brightness.sh get        -> "<current> <max>"
#   ddc-brightness.sh set <0-100>
# Needs: i2c-tools, the i2c-dev module and membership of the i2c group.

CACHE="${XDG_RUNTIME_DIR:-/tmp}/ddc-brightness.bus"

# Reads VCP 0x10; prints "cur max" or fails
read_vcp() {
    local bus=$1 r
    i2ctransfer -y "$bus" w5@0x37 0x51 0x82 0x01 0x10 0xac >/dev/null 2>&1 || return 1
    sleep 0.06
    r=$(i2ctransfer -y "$bus" r12@0x37 2>/dev/null) || return 1
    set -- $r
    # Reply: 6e 88 02 <result> 10 <type> <max hi> <max lo> <cur hi> <cur lo> <chk>
    [[ $1 == 0x6e && $2 == 0x88 && $3 == 0x02 && $4 == 0x00 && $5 == 0x10 ]] || return 1
    echo "$(( ($9 << 8) | ${10} )) $(( ($7 << 8) | $8 ))"
}

find_bus() {
    local b n
    if [[ -s $CACHE ]] && read_vcp "$(<"$CACHE")" >/dev/null; then cat "$CACHE"; return 0; fi
    for d in /sys/class/i2c-dev/i2c-*; do
        n=${d##*-}
        # Only graphics adapters can carry a monitor's DDC channel
        grep -qiE 'nvidia|amdgpu|i915|dp|hdmi|dvi' "$d/name" 2>/dev/null || continue
        if read_vcp "$n" >/dev/null; then echo "$n" | tee "$CACHE"; return 0; fi
    done
    return 1
}

bus=$(find_bus) || { echo "no DDC monitor found" >&2; exit 1; }

case $1 in
    get) read_vcp "$bus" ;;
    set)
        v=$(( $2 ))
        (( v < 0 )) && v=0
        (( v > 100 )) && v=100
        hi=$(( v >> 8 )); lo=$(( v & 255 ))
        chk=$(( 0x6e ^ 0x51 ^ 0x84 ^ 0x03 ^ 0x10 ^ hi ^ lo ))
        i2ctransfer -y "$bus" w7@0x37 0x51 0x84 0x03 0x10 $hi $lo $chk
        ;;
    *) echo "usage: $0 get | set <0-100>" >&2; exit 2 ;;
esac
