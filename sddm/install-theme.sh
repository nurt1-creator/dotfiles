#!/usr/bin/env bash
# Installs the "glass" SDDM theme. Run as your normal user; asks for sudo.
# Undo: restore /etc/sddm.conf from /etc/sddm.conf.bak
set -euo pipefail
((EUID != 0)) || { echo "Run as your normal user, not root"; exit 1; }

src="$(cd "$(dirname "$0")" && pwd)/glass"
theme=/usr/share/sddm/themes/glass
data=/var/lib/sddm-glass

# Theme code stays root-owned; only wallpaper and colors are user-writable
sudo install -d -m755 "$theme"
sudo install -m644 "$src"/{Main.qml,metadata.desktop,theme.conf} "$theme/"
sudo install -d -m755 -o "$USER" "$data"
sudo ln -sfn "$data/theme.conf.user" "$theme/theme.conf.user"
"$HOME/.config/hypr/Scripts/sddm-sync.sh"

# /etc/sddm.conf overrides sddm.conf.d, so the theme is set there
conf=/etc/sddm.conf
sudo touch "$conf"
[[ -e $conf.bak ]] || sudo cp "$conf" "$conf.bak"
set_key() { # section key value
    if sudo grep -q "^$2=" "$conf"; then
        sudo sed -i "s|^$2=.*|$2=$3|" "$conf"
    elif sudo grep -qxF "[$1]" "$conf"; then
        sudo sed -i "/^\[$1\]/a $2=$3" "$conf"
    else
        printf '\n[%s]\n%s=%s\n' "$1" "$2" "$3" | sudo tee -a "$conf" >/dev/null
    fi
}
set_key Theme Current glass
# No on-screen keyboard
set_key General InputMethod ""

echo "Done. The new login screen appears after the next logout or reboot."
