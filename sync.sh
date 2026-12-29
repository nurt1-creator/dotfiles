#!/usr/bin/env bash
# Copies the current configs from ~/.config into this repository.
set -e
repo="$(cd "$(dirname "$0")" && pwd)"
dirs=(hypr quickshell matugen startpage rofi kitty fastfetch btop gtk-3.0 gtk-4.0 qt6ct nvim zed)
for d in "${dirs[@]}"; do
    [ -d "$HOME/.config/$d" ] || continue
    rsync -a --delete --exclude '*.7z' --exclude '/image/online-*' "$HOME/.config/$d/" "$repo/.config/$d/"
done
mkdir -p "$repo/.config/Code - OSS/User"
cp "$HOME/.config/Code - OSS/User/settings.json" "$repo/.config/Code - OSS/User/"
cp "$HOME/.config/kdeglobals" "$repo/.config/"
cp "$HOME/.zshrc" "$HOME/.p10k.zsh" "$repo/"
echo "Done: configs copied to $repo"
