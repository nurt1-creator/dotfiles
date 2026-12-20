#!/usr/bin/env bash
# Wallpaper picker (Super+I). Shows cached previews and applies the choice
# with set-wall.sh, which also recolors the whole desktop.

walls="$HOME/.config/hypr/image"
thumbs="$HOME/.cache/wallthumbs/square"
theme="$HOME/.config/rofi/wallselect/style.rasi"
current=$(readlink -f "$HOME/.cache/current_wall" 2>/dev/null)
mkdir -p "$thumbs"

mapfile -d '' files < <(find "$walls" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print0 | sort -z)
[ ${#files[@]} -eq 0 ] && { notify-send "Wallpaper" "No images found in $walls"; exit 1; }

# Previews: square center crop, regenerated only when the wallpaper file is newer
for f in "${files[@]}"; do
    t="$thumbs/$(basename "${f%.*}").png"
    if [ ! -f "$t" ] || [ "$f" -nt "$t" ]; then
        magick "$f[0]" -thumbnail 340x340^ -gravity center -extent 340x340 "$t" 2>/dev/null &
    fi
done
wait

selected_row=0
list=""
for i in "${!files[@]}"; do
    f=${files[$i]}
    name=$(basename "${f%.*}")
    [ "$f" = "$current" ] && selected_row=$i
    list+="$name\0icon\x1f$thumbs/$name.png\n"
done

choice=$(printf "$list" | rofi -dmenu -i -selected-row "$selected_row" -theme "$theme")
[ -z "$choice" ] && exit 0

for f in "${files[@]}"; do
    if [ "$(basename "${f%.*}")" = "$choice" ]; then
        exec "$HOME/.config/hypr/Scripts/set-wall.sh" "$f"
    fi
done
