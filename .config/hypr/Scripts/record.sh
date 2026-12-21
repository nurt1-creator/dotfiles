#!/usr/bin/env bash
# Screen recording with gpu-screen-recorder (desktop sound, no microphone).
#
#   record.sh screen|area   - start recording; if one is running, stop it
# Saves to ~/Videos/Recordings.

dir="$HOME/Videos/Recordings"
pidfile="${XDG_RUNTIME_DIR:-/tmp}/record.pid"
notify() { notify-send -a Recording "$@"; }

# Already recording: stop. SIGINT makes the recorder finish the file.
if [ -f "$pidfile" ]; then
    pid=$(cat "$pidfile")
    if [[ $(cat "/proc/$pid/comm" 2>/dev/null) == gpu-screen-reco* ]]; then
        kill -INT "$pid"
        exit 0
    fi
    rm -f "$pidfile"
fi

command -v gpu-screen-recorder >/dev/null || { notify "Recording" "gpu-screen-recorder is not installed"; exit 1; }

case "${1:-screen}" in
    screen) target=(-w "$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')") ;;
    area)
        region=$(slurp -f '%wx%h+%x+%y') || exit 0
        target=(-w region -region "$region")
        ;;
    *) echo "Usage: record.sh screen|area"; exit 1 ;;
esac

mkdir -p "$dir"
file="$dir/Recording_$(date +%Y-%m-%d-%H-%M-%S).mp4"

gpu-screen-recorder "${target[@]}" -f 60 -a default_output -o "$file" >"$pidfile.log" 2>&1 &
pid=$!
echo "$pid" > "$pidfile"
notify -t 2000 "Recording started" "Press the same keys to stop"
wait "$pid"
status=$?
rm -f "$pidfile"

if ((status == 0)) && [ -s "$file" ]; then
    action=$(notify -A open="Open folder" "Recording saved" "${file/#$HOME/\~}")
    [ "$action" = "open" ] && xdg-open "$dir"
else
    notify "Recording failed" "$(tail -n 3 "$pidfile.log")"
fi
