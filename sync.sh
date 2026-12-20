#!/usr/bin/env bash
# Копирует актуальные конфиги из ~/.config в этот репозиторий.
set -e
repo="$(cd "$(dirname "$0")" && pwd)"
dirs=(hypr quickshell matugen waybar rofi kitty swaync swaylock fastfetch btop gtk-3.0 nvim zed)
for d in "${dirs[@]}"; do
    [ -d "$HOME/.config/$d" ] || continue
    rsync -a --delete --exclude '*.7z' "$HOME/.config/$d/" "$repo/.config/$d/"
done
mkdir -p "$repo/.config/Code - OSS/User"
cp "$HOME/.config/Code - OSS/User/settings.json" "$repo/.config/Code - OSS/User/"
cp "$HOME/.zshrc" "$HOME/.p10k.zsh" "$repo/"
echo "Готово: конфиги скопированы в $repo"
