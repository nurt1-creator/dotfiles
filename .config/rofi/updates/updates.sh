#!/usr/bin/env bash
# Update menu (Super+U): pending pacman, AUR (yay / paru) and Flatpak updates.
# The chosen update runs in a terminal, where you confirm it as usual.

dir="$HOME/.config/rofi/updates"
helper=$(command -v yay || command -v paru)

notify-send -a Updates -t 4000 -h string:x-canonical-private-synchronous:updates "Checking for updates…"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# checkupdates (pacman-contrib) looks for new versions without touching the
# system database; plain "pacman -Qu" only knows what was last synced
if command -v checkupdates >/dev/null; then
    checkupdates >"$tmp/repo" 2>/dev/null &
    note=""
else
    pacman -Qu >"$tmp/repo" 2>/dev/null &
    note="  ·  install pacman-contrib for a fresh list"
fi
[ -n "$helper" ] && "$helper" -Qua >"$tmp/aur" 2>/dev/null &
command -v flatpak >/dev/null &&
    flatpak remote-ls --updates --app --columns=application,version >"$tmp/flatpak" 2>/dev/null &
wait

count() { cat "$tmp/$1" 2>/dev/null | grep -c . || true; }
repo=$(count repo) aur=$(count aur) flat=$(count flatpak)
total=$((repo + aur + flat))

if ((total == 0)); then
    notify-send -a Updates -h string:x-canonical-private-synchronous:updates "System is up to date" "${note#  ·  }"
    exit 0
fi

# Actions first, then what would be updated
actions=() modes=()
add() { actions+=("$1"); modes+=("$2"); }
add "Update everything ($total)" all
((repo)) && add "Only pacman ($repo)" repo
((aur)) && add "Only AUR ($aur)" aur
((flat)) && add "Only Flatpak ($flat)" flatpak

rows() {
    local a f
    for a in "${actions[@]}"; do printf '%s\0icon\x1fsystem-software-update\n' "$a"; done
    for f in repo aur flatpak; do
        [ -f "$tmp/$f" ] || continue
        sed "s/$/  ·  $f/" "$tmp/$f"
    done
}

summary="pacman $repo  ·  AUR $aur"
command -v flatpak >/dev/null && summary+="  ·  Flatpak $flat"

idx=$(rows | rofi -dmenu -i -format i -mesg "$summary$note" -theme "$dir/style.rasi")
# Only the action rows do something; package rows are information
[[ $idx =~ ^[0-9]+$ ]] && ((idx < ${#modes[@]})) || exit 0

exec kitty --class updates --title Updates "$dir/run-update.sh" "${modes[$idx]}"
