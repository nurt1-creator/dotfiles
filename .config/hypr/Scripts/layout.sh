#!/bin/bash
#
# layout.sh - keyboard layout change notification (Hyprland + Quickshell notifications)
#
#   layout.sh          switch to the next layout and show a notification
#   layout.sh show     only show a notification for the current layout
#   layout.sh listen   watch for layout changes (made any way) and notify
#
# Requires: hyprctl, jq, notify-send, flock; socat for the listen mode.
# The kanji on the left is drawn as an SVG icon, so any CJK font is needed
# (Noto Sans CJK / JP, Source Han Sans, ...).

ACCENT="#61AFEF" # kanji color
PLATE="#282B31"  # background plate color behind the kanji
TIMEOUT=1500     # how long the notification stays, in milliseconds

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/layout-notify"
LOCK_FILE="$RUNTIME_DIR/layout-notify.lock"
ID_FILE="$RUNTIME_DIR/layout-notify.id"
mkdir -p "$CACHE_DIR"

# Errors from a keybind are invisible, so show them as a notification too
die() {
  echo "layout.sh: $1" >&2
  notify-send -a "Layout" -u critical -t 5000 "layout.sh: error" "$1" 2>/dev/null
  exit 1
}

# Kanji for each layout. Add your own lines here.
kanji_for() {
  case "$1" in
  us | gb) echo "英" ;; # English
  ru) echo "露" ;;      # Russian
  jp) echo "日" ;;      # Japanese
  ua) echo "烏" ;;      # Ukrainian
  by) echo "白" ;;      # Belarusian
  de) echo "独" ;;      # German
  fr) echo "仏" ;;      # French
  es) echo "西" ;;      # Spanish
  it) echo "伊" ;;      # Italian
  pl) echo "波" ;;      # Polish
  cn) echo "中" ;;      # Chinese
  kr) echo "韓" ;;      # Korean
  *) echo "言" ;;       # "language" - fallback for an unknown layout
  esac
}

# "English (US)" -> us, "Russian" -> ru (the names hyprctl uses for the active layout)
code_from_keymap() {
  local k="${1,,}"
  case "$k" in
  "english (uk)"* | *"united kingdom"*) echo gb ;;
  english*) echo us ;;
  russian*) echo ru ;;
  japanese*) echo jp ;;
  ukrainian*) echo ua ;;
  belarus*) echo by ;;
  german*) echo de ;;
  french*) echo fr ;;
  spanish*) echo es ;;
  italian*) echo it ;;
  polish*) echo pl ;;
  chinese*) echo cn ;;
  korean*) echo kr ;;
  *) echo "${k:0:2}" ;;
  esac
}

# Sets the variables: cur (current layout) and next (next layout)
read_state() {
  local keymap layouts list idx i cmd
  for cmd in hyprctl jq notify-send; do
    command -v "$cmd" >/dev/null || die "command not found: $cmd"
  done

  IFS=$'\t' read -r keymap layouts < <(
    hyprctl devices -j 2>/dev/null | jq -r '
            .keyboards | (map(select(.main == true))[0] // .[0])
            | "\(.active_keymap)\t\(.layout)"' 2>/dev/null
  )
  { [ -z "$keymap" ] || [ "$keymap" = "null" ]; } &&
    die "hyprctl returned no keyboard/layout (is Hyprland running?)"

  IFS=, read -ra list <<<"$layouts"
  [ "${#list[@]}" -lt 2 ] &&
    die "only one layout is set in the Hyprland config ($layouts), nothing to switch to; set two, e.g. us,ru"
  cur=$(code_from_keymap "$keymap")

  idx=0
  for i in "${!list[@]}"; do
    [ "${list[i]}" = "$cur" ] && idx=$i
  done
  next="${list[(idx + 1) % ${#list[@]}]}"
}

# SVG icon: a rounded plate with the kanji filling it, almost no padding
make_icon() {
  local file="$CACHE_DIR/$1.svg"
  cat >"$file" <<EOF
<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">
  <rect width="96" height="96" rx="18" fill="$PLATE"/>
  <text x="48" y="75" font-size="78" text-anchor="middle" fill="$ACCENT"
        font-family="Noto Sans CJK JP, Noto Sans JP, Source Han Sans, sans-serif">$(kanji_for "$1")</text>
</svg>
EOF
  echo "$file"
}

# Shows the notification, replacing the previous one (no stacking on fast switching)
notify_layout() {
  local icon body id new_id
  icon=$(make_icon "$cur")
  body=$(printf 'Current layout: <span weight="bold">%s</span>\n<span size="small">%s</span>' \
    "${cur^^}" "${next,,}")

  exec 200>"$LOCK_FILE"
  flock 200

  id=0
  [ -f "$ID_FILE" ] && id=$(<"$ID_FILE")
  new_id=$(notify-send -p -r "${id:-0}" -t "$TIMEOUT" -a "Layout" -i "$icon" \
    -h string:x-canonical-private-synchronous:layout \
    -h boolean:transient:true \
    "" "$body")
  [ -n "$new_id" ] && echo "$new_id" >"$ID_FILE"
}

case "$1" in
"" | next)
  hyprctl switchxkblayout all next >/dev/null 2>&1 ||
    die "hyprctl switchxkblayout failed"
  read_state
  notify_layout
  ;;
show)
  read_state
  notify_layout
  ;;
listen)
  sock="$RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"
  [ -S "$sock" ] || {
    echo "layout.sh: Hyprland socket not found: $sock" >&2
    exit 1
  }
  last=""
  socat -u "UNIX-CONNECT:$sock" - | while IFS= read -r line; do
    [[ $line == activelayout\>\>* ]] || continue
    read_state
    [ "$cur" = "$last" ] && continue # several keyboards send the same event
    last=$cur
    notify_layout
  done
  ;;
*)
  echo "Usage: $0 [next|show|listen]"
  exit 1
  ;;
esac
