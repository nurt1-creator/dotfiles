#!/usr/bin/env bash
# Ставит обои и перекрашивает весь рабочий стол под них (через matugen).
#
#   set-wall.sh /путь/к/картинке   — поставить новые обои
#   set-wall.sh                    — вернуть последние обои (для автозапуска)

walls="$HOME/.config/hypr/image"
current="$HOME/.cache/current_wall"   # ссылка на текущие обои

wall="$1"
[ -z "$wall" ] && wall=$(readlink -f "$current" 2>/dev/null)
[ -f "$wall" ] || wall=$(find "$walls" -maxdepth 1 -type f | sort | head -n 1)
[ -f "$wall" ] || { notify-send "Обои" "Не найдено ни одной картинки в $walls"; exit 1; }

# Демон обоев должен работать
if ! awww query >/dev/null 2>&1; then
    awww-daemon >/dev/null 2>&1 &
    for _ in $(seq 20); do awww query >/dev/null 2>&1 && break; sleep 0.1; done
fi

awww img "$wall" \
    --transition-type wave \
    --transition-step 120 \
    --transition-fps 240 \
    --transition-duration 1.5

mkdir -p "$HOME/.cache"
ln -sfn "$wall" "$current"

# Палитра из обоев → kitty, rofi, swaync, waybar, рамки окон, quickshell
if ! err=$(matugen image "$wall" -m dark --source-color-index 0 -q 2>&1); then
    notify-send "Тема" "matugen не смог создать палитру: $err"
    exit 1
fi
