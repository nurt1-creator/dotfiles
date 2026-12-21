#!/usr/bin/env bash
# Screenshot menu (Super+S). Saves to ~/Pictures/Screenshots and copies to the clipboard.

theme="$HOME/.config/rofi/screenshot/style.rasi"
dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/Screenshot_$(date +%Y-%m-%d-%H-%M-%S).png"

tile() { printf '<span font="Material Symbols Rounded 30">%s</span>\n%s' "$1" "$2"; }

screen=$(tile screenshot_monitor Screen)
area=$(tile screenshot_region Area)
window=$(tile select_window Window)
in5=$(tile timer "In 5s")
in10=$(tile timer_10 "In 10s")

# Recording tiles; while recording they turn into a single Stop tile
if [ -f "${XDG_RUNTIME_DIR:-/tmp}/record.pid" ]; then
    rec=("$(tile stop_circle Stop)")
else
    rec=("$(tile videocam Record)" "$(tile screen_record "Rec area")")
fi

choose() {
    printf '%s\0' "$@" | rofi -dmenu -sep '\0' -eh 4 -l 1 -markup-rows -i \
        -mesg "<b>Screenshot</b>  ·  ${dir/#$HOME/\~}" -theme "$theme"
}

# Shows the result; clicking "Open" opens the image
done_notify() {
    if [ -f "$file" ]; then
        wl-copy < "$file"
        action=$(notify-send -a Screenshot -i "$file" -A open=Open \
            "Screenshot saved" "Copied to clipboard")
        [ "$action" = "open" ] && xdg-open "$file"
    else
        notify-send -a Screenshot "Screenshot canceled"
    fi
}

countdown() {
    for s in $(seq "$1" -1 1); do
        notify-send -a Screenshot -t 900 -h string:x-canonical-private-synchronous:shot "Taking a screenshot in $s"
        sleep 1
    done
    qs ipc call notifications clearPopups >/dev/null 2>&1
    sleep 0.3
}

focused_monitor() { hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'; }

choice=$(choose "$screen" "$area" "$window" "$in5" "$in10" "${rec[@]}")
record="$HOME/.config/hypr/Scripts/record.sh"
case "$choice" in
    *Stop) exec "$record" screen ;;
    *">"$'\n'"Record") sleep 0.4; exec "$record" screen ;;
    *"Rec area") sleep 0.2; exec "$record" area ;;
esac

case "$choice" in
    "$screen") sleep 0.4; grim -o "$(focused_monitor)" "$file" ;;
    "$area")   sleep 0.2; geom=$(slurp) && grim -g "$geom" "$file" ;;
    "$window") sleep 0.4; grim -g "$(hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')" "$file" ;;
    "$in5")    countdown 5;  grim -o "$(focused_monitor)" "$file" ;;
    "$in10")   countdown 10; grim -o "$(focused_monitor)" "$file" ;;
    *) exit 0 ;;
esac
done_notify
