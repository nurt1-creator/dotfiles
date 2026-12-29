#!/usr/bin/env bash
# Media keys for every player: MPRIS players through playerctl, and Spotify Soloist,
# which has no MPRIS support.
#
#   media.sh play-pause | next | previous | pause | title
#
# The player that is playing gets the command; when nothing plays, the last one used.

soloist="$HOME/.local/bin/soloist"
last="${XDG_RUNTIME_DIR:-/tmp}/media-last"

spotify() { "$soloist" ctl "$@" 2>/dev/null; }
state=""
[ -x "$soloist" ] && state=$(spotify now --json | jq -r '"\(.status) \(.item.decorations.identity.name // "")"' 2>/dev/null)

case "$state" in
    playing*|buffering*) target=spotify ;;
    *)
        if playerctl -a status 2>/dev/null | grep -q Playing; then target=mpris
        elif [ -n "$state" ] && [ "$(cat "$last" 2>/dev/null)" = spotify ]; then target=spotify
        elif playerctl status >/dev/null 2>&1; then target=mpris
        else target=spotify
        fi ;;
esac

case "$1" in
    title)
        if [ "$target" = spotify ]; then echo "${state#* }"
        else playerctl metadata --format '{{title}}' 2>/dev/null; fi
        exit ;;
    pause)   # everything, for suspend
        [[ $state = playing* ]] && spotify pause
        playerctl -a pause 2>/dev/null
        exit 0 ;;
esac

echo "$target" > "$last"
if [ "$target" = mpris ]; then playerctl "$1"; exit; fi
case "$1" in
    play-pause) if [[ $state = playing* || $state = buffering* ]]; then spotify pause; else spotify play; fi ;;
    next)       spotify next ;;
    previous)   spotify prev ;;
esac
