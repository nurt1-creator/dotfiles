#!/bin/bash

folder="$HOME/.config/hypr/image/"
theme="$HOME/.config/rofi/apps.rasi"
backup="$theme.bak"

# Получаем текущие обои через awww
current_wallpaper=$(awww query 2>/dev/null | grep -oP 'Image:\s*\K.*' | head -n 1)

# Если обои не найдены — используем стандартные
if [ -z "$current_wallpaper" ] || [ ! -f "$current_wallpaper" ]; then
    current_wallpaper="$folder/default.jpg"
fi

# Создаём резервную копию темы Rofi
cp "$theme" "$backup" || exit 1

# Подставляем текущие обои в background-image
sed -i "s|background-image:.*|background-image: url(\"$current_wallpaper\", height);|" "$theme"

# Генерируем список обоев с превью
entries=""

for wp in "$folder"/*.{jpg,jpeg,png,svg}; do
    [ -f "$wp" ] || continue

    filename=$(basename "$wp")
    entries+="$filename\x00icon\x1f$wp\n"
done

# Открываем Rofi
selected=$(printf '%b' "$entries" |
    rofi -dmenu -markup-rows -show-icons \
    -theme "$theme" -p "Select wallpaper:")

# Восстанавливаем оригинальную тему Rofi
mv "$backup" "$theme"

# Устанавливаем выбранные обои
if [ -n "$selected" ]; then
    full_path="$folder/$selected"

    if [ -f "$full_path" ]; then
        awww img "$full_path" && wal -i "$full_path"
    fi
fi

