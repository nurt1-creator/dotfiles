#!/usr/bin/env bash
# Sets the wallpaper and recolors the whole desktop to match it (via matugen).
#
#   set-wall.sh /path/to/image   - set a new wallpaper
#   set-wall.sh                  - restore the last wallpaper (used on login)
#
# Live wallpapers: a video next to the image with the same name (forest.jpg + forest.mp4)
# plays on top of it. Everything else (colors, lock screen, ...) uses the image.

walls="$HOME/.config/hypr/image"
current="$HOME/.cache/current_wall"   # symlink to the current wallpaper
player="$HOME/.config/quickshell/livewall"

wall="$1"
[ -z "$wall" ] && wall=$(readlink -f "$current" 2>/dev/null)
[ -f "$wall" ] || wall=$(find "$walls" -maxdepth 1 -type f | sort | head -n 1)
[ -f "$wall" ] || { notify-send "Wallpaper" "No images found in $walls"; exit 1; }

# Make sure the wallpaper daemon is running
if ! awww query >/dev/null 2>&1; then
    awww-daemon >/dev/null 2>&1 &
    for _ in $(seq 20); do awww query >/dev/null 2>&1 && break; sleep 0.1; done
fi

# "quickshell", not "qs": reload_bar.sh restarts the bar by the name "qs"
pkill -f "^quickshell -p $player" 2>/dev/null
video="${wall%.*}.mp4"
[ -f "$video" ] && LIVE_WALL="$video" setsid -f quickshell -p "$player" >/dev/null 2>&1

awww img "$wall" \
    --transition-type wave \
    --transition-step 120 \
    --transition-fps 240 \
    --transition-duration 1.5

mkdir -p "$HOME/.cache"
ln -sfn "$wall" "$current"

# Images downloaded by the wallpaper picker (online-*) are kept only while in use
for old in "$walls"/online-*; do
    [ -f "$old" ] && [ "${old%.*}" != "${wall%.*}" ] && rm -f -- "$old"
done

# Palette from the wallpaper -> kitty, rofi, window borders, quickshell
if ! err=$(matugen image "$wall" -m dark --source-color-index 0 -q 2>&1); then
    notify-send "Theme" "matugen failed to build a palette: $err"
    exit 1
fi

# Login screen follows the wallpaper too (in the background, blurring takes a moment)
"$HOME/.config/hypr/Scripts/sddm-sync.sh" &
