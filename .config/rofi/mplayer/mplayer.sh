#!/usr/bin/env bash
# Music controls (Super+M) for any MPRIS player (Spotify, browser, mpv, ...).

theme="$HOME/.config/rofi/mplayer/style.rasi"
cover="$HOME/.cache/rofi-cover.png"

esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }
icon() { printf '%s' "$1"; }   # Material Symbols ligature (font set in style.rasi)

status=$(playerctl status 2>/dev/null)
if [ -z "$status" ]; then
    mesg="<b>Nothing is playing</b>"
    art=""
else
    title=$(playerctl metadata title 2>/dev/null | esc)
    artist=$(playerctl metadata artist 2>/dev/null | esc)
    player=$(playerctl metadata --format '{{playerName}}' 2>/dev/null)
    pos=$(playerctl position --format '{{duration(position)}}' 2>/dev/null)
    len=$(playerctl metadata --format '{{duration(mpris:length)}}' 2>/dev/null)
    mesg="<b>${title:-Unknown track}</b>"
    [ -n "$artist" ] && mesg+="\n<span alpha='70%'>$artist</span>"
    meta="$player"; [ -n "$len" ] && meta="$pos / $len  ·  $player"
    mesg+="\n<span size='small' alpha='55%'>$meta</span>"

    # Cover art: local file or downloaded from the web
    url=$(playerctl metadata mpris:artUrl 2>/dev/null)
    art=""
    case "$url" in
        file://*) magick "${url#file://}" -thumbnail 300x300^ -gravity center -extent 300x300 "$cover" 2>/dev/null && art=$cover ;;
        http*)    curl -sfL --max-time 2 "$url" -o "$cover.tmp" &&
                  magick "$cover.tmp" -thumbnail 300x300^ -gravity center -extent 300x300 "$cover" 2>/dev/null && art=$cover ;;
    esac
fi

[ "$status" = "Playing" ] && play=$(icon pause) || play=$(icon play_arrow)
prev=$(icon skip_previous)
next=$(icon skip_next)
back=$(icon replay_10)
fwd=$(icon forward_10)
stop=$(icon stop)

args=(-dmenu -markup-rows -i -mesg "$(printf '%b' "$mesg")" -theme "$theme" -selected-row 2)
if [ -n "$art" ]; then
    args+=(-theme-str "icon-cover { filename: \"$art\"; }")
else
    args+=(-theme-str "icon-cover { enabled: false; }")
fi

choice=$(printf '%s\n' "$back" "$prev" "$play" "$next" "$fwd" "$stop" | rofi "${args[@]}")
case "$choice" in
    "$play") playerctl play-pause ;;
    "$prev") playerctl previous ;;
    "$next") playerctl next ;;
    "$back") playerctl position 10- ;;
    "$fwd")  playerctl position 10+ ;;
    "$stop") playerctl stop ;;
esac
