#!/bin/bash

folder="$HOME/.config/hypr/image"
theme="$HOME/.config/rofi/apps.rasi"

# Демон swww должен быть запущен, иначе "swww img" ничего не сделает
if ! awww query >/dev/null 2>&1; then
    awww-daemon >/dev/null 2>&1 &
    sleep 1
fi

# Список обоев с иконками. Через -print0 и read -d '' корректно
# обрабатываются имена файлов с пробелами.
selected=$(
    find "$folder" -maxdepth 1 -type f \
        \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.svg" \) \
        -print0 | sort -z |
    while IFS= read -r -d '' wp; do
        printf '%s\0icon\x1f%s\n' "$(basename "$wp")" "$wp"
    done | rofi -dmenu -show-icons -theme "$theme" -p "Select wallpaper:"
)

[ -z "$selected" ] && exit 0

full_path="$folder/$selected"

if [ ! -f "$full_path" ]; then
    notify-send "Wallpaper" "Файл не найден: $full_path"
    exit 1
fi

# Устанавливаем и показываем ошибку, если swww её вернёт
if ! err=$(awww img "$full_path" 2>&1); then
    notify-send "Wallpaper: ошибка swww" "$err"
    exit 1
fi
