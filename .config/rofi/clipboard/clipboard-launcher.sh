#!/usr/bin/env bash
# Clipboard history (Super+V) on top of cliphist. Images get a preview.

theme="$HOME/.config/rofi/clipboard/style.rasi"
thumbs="$HOME/.cache/cliphist-thumbs"
mkdir -p "$thumbs"

mapfile -t lines < <(cliphist list)

esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }

build() {
    printf 'Clear history\0icon\x1fuser-trash\n'
    for line in "${lines[@]}"; do
        id=${line%%$'\t'*}
        text=${line#*$'\t'}
        if [[ $text =~ ^\[\[\ binary\ data\ .*\ (png|jpe?g|webp|bmp|gif)\ ([0-9]+x[0-9]+)\ \]\]$ ]]; then
            t="$thumbs/$id.png"
            [ -f "$t" ] || cliphist decode <<<"$line" | magick - -thumbnail 72x72^ -gravity center -extent 72x72 "$t" 2>/dev/null
            printf 'Image  <span alpha="60%%">%s</span>\0icon\x1f%s\n' "${BASH_REMATCH[2]}" "$t"
        else
            printf '%s\0icon\x1fedit-paste\n' "$(printf '%s' "${text:0:200}" | tr -s '[:space:]' ' ' | esc)"
        fi
    done
}

idx=$(build | rofi -dmenu -i -markup-rows -format i -selected-row 1 -theme "$theme")
[ -z "$idx" ] && exit 0

if [ "$idx" -eq 0 ]; then
    cliphist wipe && rm -f "$thumbs"/*.png
    notify-send -a Clipboard -t 1500 "Clipboard history cleared"
else
    cliphist decode <<<"${lines[$((idx - 1))]}" | wl-copy
fi
