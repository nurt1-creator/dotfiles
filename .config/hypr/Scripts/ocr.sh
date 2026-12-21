#!/usr/bin/env bash
# Select an area of the screen; the text in it (Russian and English) goes to the clipboard.

notify() { notify-send -a "Text capture" "$@"; }
command -v tesseract >/dev/null || { notify "Text capture" "tesseract is not installed"; exit 1; }

geom=$(slurp) || exit 0
img=$(mktemp --suffix=.png)
trap 'rm -f "$img"' EXIT

# Upscaled grayscale reads much better than raw screen pixels
grim -g "$geom" - | magick png:- -colorspace Gray -resize 300% "$img" || exit 1
if ! text=$(tesseract "$img" - -l rus+eng 2>/dev/null); then
    notify "Text capture failed" "Are the rus and eng tesseract packs installed?"
    exit 1
fi
# Drop empty lines and the trailing form feed
text=$(printf '%s' "$text" | tr -d '\f' | sed '/^[[:space:]]*$/d')

if [ -z "$text" ]; then
    notify "No text found"
else
    printf '%s' "$text" | wl-copy
    notify "Text copied" "$(printf '%s' "$text" | head -c 200 | sed 's/&/\&amp;/g; s/</\&lt;/g')"
fi
