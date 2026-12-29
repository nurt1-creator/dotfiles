#!/usr/bin/env bash
# Power menu (Super+Backspace). Reboot, shut down and log out ask for confirmation.

theme="$HOME/.config/rofi/powermenu/style.rasi"

# "<icon>\n<label>" — the icon is a Material Symbols ligature, rendered large
tile() {
    printf '<span font="Material Symbols Rounded 30">%s</span>\n%s' "$1" "$2"
}

uptime=$(uptime -p | sed 's/^up //')
header="<b>$USER</b>  ·  up $uptime"

lock=$(tile lock Lock)
suspend=$(tile bedtime Sleep)
logout=$(tile logout "Log out")
reboot=$(tile restart_alt Reboot)
shutdown=$(tile power_settings_new "Shut down")


choose() {
    local mesg=$1; shift
    printf '%s\0' "$@" | rofi -dmenu -sep '\0' -eh 4 -markup-rows -i \
        -mesg "$mesg" -theme "$theme" \
        -theme-str "listview { columns: $#; }" \
        -theme-str "window { width: $(( $# * 125 + 30 ))px; }"
}

confirm() {
    local yes no
    yes=$(tile check "$1")
    no=$(tile close Cancel)
    [ "$(choose "<b>$1?</b>" "$yes" "$no")" = "$yes" ]
}

lock_screen() {
    pidof hyprlock >/dev/null || { setsid -f hyprlock >/dev/null 2>&1; }
}

case "$(choose "$header" "$lock" "$suspend" "$logout" "$reboot" "$shutdown")" in
    "$lock")     lock_screen ;;
    "$suspend")  "$HOME/.config/hypr/Scripts/media.sh" pause; lock_screen; sleep 0.5; systemctl suspend ;;
    "$logout")   confirm "Log out"   && hyprctl dispatch 'hl.dsp.exit()' ;;
    "$reboot")   confirm "Reboot"    && systemctl reboot ;;
    "$shutdown") confirm "Shut down" && systemctl poweroff ;;
esac
