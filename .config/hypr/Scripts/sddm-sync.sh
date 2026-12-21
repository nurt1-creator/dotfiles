#!/usr/bin/env bash
# Copies the wallpaper and colors to the SDDM "glass" theme, so the login screen
# matches the desktop. SDDM cannot read $HOME, hence a separate directory.
# Does nothing until sddm/install-theme.sh has created that directory.

dir="${SDDM_GLASS_DIR:-/var/lib/sddm-glass}"
[ -d "$dir" ] && [ -w "$dir" ] || exit 0

wall=$(readlink -f "$HOME/.cache/current_wall")
colors="$HOME/.config/quickshell/colors.json"
[ -f "$wall" ] && [ -f "$colors" ] || exit 0

# Same look as hyprlock: blurred and darkened
magick "${wall}[0]" -resize 1920x1080^ -gravity center -extent 1920x1080 \
    -blur 0x18 -modulate 60,115 -quality 92 "$dir/background.tmp.jpg" &&
    mv "$dir/background.tmp.jpg" "$dir/background.jpg"

{
    echo "[General]"
    echo "background=$dir/background.jpg"
    jq -r '"primary=\"\(.primary)\"",
           "text=\"\(.onSurface)\"",
           "textDim=\"\(.onSurfaceVariant)\"",
           "error=\"\(.error)\"",
           "surface=\"\(.surface)\"",
           "surfaceHighest=\"\(.surfaceContainerHighest)\""' "$colors"
} > "$dir/theme.conf.user"
chmod 644 "$dir"/*
