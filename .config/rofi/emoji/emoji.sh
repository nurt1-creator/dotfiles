#!/usr/bin/env bash
# Emoji and symbol picker (Super+period). Search in English or Russian,
# the choice is copied to the clipboard. Recently used ones come first.
# emoji.tsv is built from Unicode emoji-test.txt and CLDR annotations.

dir="$HOME/.config/rofi/emoji"
recent="$HOME/.local/state/emoji-recent"
mkdir -p "$(dirname "$recent")"
touch "$recent"

# Recent entries first, then everything else; keywords are searchable but hidden
choice=$(awk -F'\t' '
    FILENAME == ARGV[1] { order[++n] = $0; next }
    { words[$1] = $2; all[++m] = $1 }
    function row(e) { if (e in words && !seen[e]++) printf "%s%cmeta%c%s\n", e, 0, 31, words[e] }
    END { for (i = 1; i <= n; i++) row(order[i]); for (i = 1; i <= m; i++) row(all[i]) }
' "$recent" "$dir/emoji.tsv" | rofi -dmenu -i -theme "$dir/style.rasi")
[ -z "$choice" ] && exit 0

printf '%s' "$choice" | wl-copy
# Keep the 20 latest
{ echo "$choice"; grep -vxF -- "$choice" "$recent"; } | head -n 20 > "$recent.tmp" && mv "$recent.tmp" "$recent"
notify-send -a Emoji -t 1500 "$choice copied"
