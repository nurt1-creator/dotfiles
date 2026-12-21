#!/usr/bin/env bash
# Runs the update chosen in updates.sh:  run-update.sh all|repo|aur|flatpak

helper=$(command -v yay || command -v paru)
status=0

case "$1" in
    all)
        if [ -n "$helper" ]; then "$helper" -Syu; else sudo pacman -Syu; fi || status=1
        if command -v flatpak >/dev/null; then flatpak update || status=1; fi
        ;;
    repo)    sudo pacman -Syu || status=1 ;;
    aur)     "$helper" -Sua || status=1 ;;
    flatpak) flatpak update || status=1 ;;
    *) echo "Usage: run-update.sh all|repo|aur|flatpak"; exit 1 ;;
esac

echo
((status)) && echo "Finished with errors, see above." || echo "Done."
read -rp "Press Enter to close "
