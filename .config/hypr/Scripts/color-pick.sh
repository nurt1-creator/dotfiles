#!/usr/bin/env bash
# Color picker: click a pixel, its hex code goes to the clipboard.

command -v hyprpicker >/dev/null || { notify-send -a "Color picker" "Color picker" "hyprpicker is not installed"; exit 1; }
color=$(hyprpicker -l)
[ -z "$color" ] && exit 0
printf '%s' "$color" | wl-copy

swatch="${XDG_RUNTIME_DIR:-/tmp}/color-pick.png"
magick -size 64x64 "xc:$color" "$swatch"
notify-send -a "Color picker" -i "$swatch" "$color" "Copied to clipboard"
