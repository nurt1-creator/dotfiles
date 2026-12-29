#!/usr/bin/env bash
# Installer for these dotfiles (Arch Linux + Hyprland + Quickshell).
#
#   ./install.sh             interactive install
#   ./install.sh --yes       accept the defaults, no questions
#   ./install.sh --dry-run   only print what would be done
#   ./install.sh --no-packages   skip pacman / AUR, only copy the configs
#
# Existing configs are moved to ~/.config-backup-<date>/ before anything is
# replaced, so nothing is lost.

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
backup="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"

YES=0 DRY=0 PACKAGES=1
for arg in "$@"; do
    case "$arg" in
        -y|--yes) YES=1 ;;
        -n|--dry-run) DRY=1 ;;
        --no-packages) PACKAGES=0 ;;
        -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

# ---------- Output helpers ----------
c_accent=$'\e[1;35m' c_ok=$'\e[1;32m' c_warn=$'\e[1;33m' c_err=$'\e[1;31m' c_dim=$'\e[2m' c_off=$'\e[0m'
step() { printf '\n%s==>%s %s\n' "$c_accent" "$c_off" "$*"; }
ok()   { printf '  %s✓%s %s\n' "$c_ok" "$c_off" "$*"; }
warn() { printf '  %s!%s %s\n' "$c_warn" "$c_off" "$*"; }
die()  { printf '%sError:%s %s\n' "$c_err" "$c_off" "$*" >&2; exit 1; }

# Run a command, or only show it in --dry-run mode
run() {
    if ((DRY)); then printf '  %s$ %s%s\n' "$c_dim" "$*" "$c_off"; else "$@"; fi
}

# Yes/no question; the default is used with --yes
ask() {
    local question=$1 default=${2:-y} hint answer
    [[ $default == y ]] && hint="Y/n" || hint="y/N"
    if ((YES)); then answer=$default; else
        read -rp "  $question [$hint] " answer
        answer=${answer:-$default}
    fi
    [[ ${answer,,} == y* ]]
}

# ---------- Checks ----------
((EUID == 0)) && die "run this as your normal user, not root (sudo is used where needed)"
grep -q '^ID=arch' /etc/os-release 2>/dev/null || grep -q '^ID_LIKE=.*arch' /etc/os-release 2>/dev/null ||
    die "this installer is for Arch Linux (and Arch-based distros)"
[[ -d $repo/.config ]] || die "run the script from the dotfiles repository"
((DRY)) && warn "dry run: nothing will be changed"

# ---------- Packages ----------
core=(
    # Desktop
    hyprland hyprlock hyprsunset xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    polkit-gnome qt6-wayland qt6-svg qt6-imageformats
    # Shell (bar, notifications, widgets), launcher, theme, wallpaper
    quickshell qt6-multimedia qt6-multimedia-ffmpeg ffmpeg rofi matugen awww
    # Terminal and fonts
    kitty zsh ttf-jetbrains-mono ttf-cascadia-code-nerd noto-fonts noto-fonts-emoji papirus-icon-theme
    # Audio, network, media
    pipewire pipewire-pulse wireplumber pavucontrol playerctl networkmanager
    # Clipboard, screenshots, helpers used by the scripts
    wl-clipboard cliphist grim slurp imagemagick libnotify xdg-utils jq curl git rsync lsd
    # App theming: GTK (adw-gtk3 + libadwaita) and Qt (qt6ct) follow the wallpaper colors
    adw-gtk-theme qt6ct
    # Monitor brightness slider (DDC/CI over i2c)
    i2c-tools
    # Color picker (Super+Shift+C)
    hyprpicker
    # Lock and screen off when idle
    hypridle
    # Fresh update list for the update menu (Super+U)
    pacman-contrib
    # Screen recording (Super+R) and copying text from the screen (Super+Shift+S)
    gpu-screen-recorder tesseract tesseract-data-eng tesseract-data-rus
    # Build layout-hint (layout name next to the text cursor)
    gcc pkgconf wayland pango cairo
)
apps=(firefox dolphin zed neovim btop fastfetch)
aur=(ttf-material-symbols-variable-git)   # icon font used by Quickshell and rofi

install_packages() {
    step "Packages"
    run sudo pacman -Syu --needed --noconfirm "${core[@]}"
    ok "core packages"

    if ask "Install the apps used by the keybinds (${apps[*]})?" y; then
        run sudo pacman -S --needed --noconfirm "${apps[@]}"
        ok "apps"
    fi

    local helper=""
    command -v paru >/dev/null && helper=paru
    command -v yay >/dev/null && helper=yay
    if [[ -z $helper ]]; then
        if ask "No AUR helper found. Install yay (needed for the Material Symbols font)?" y; then
            run sudo pacman -S --needed --noconfirm base-devel git
            local tmp; tmp=$(mktemp -d)
            run git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
            if ((DRY)); then run makepkg -si --noconfirm; else (cd "$tmp/yay-bin" && makepkg -si --noconfirm); fi
            rm -rf "$tmp"
            helper=yay
        else
            warn "skipping AUR packages: install ${aur[*]} yourself, or icons will be missing"
            return
        fi
    fi
    run "$helper" -S --needed --noconfirm "${aur[@]}"
    ok "AUR packages (${aur[*]})"
}

# ---------- Configs ----------
install_configs() {
    step "Configs (old ones go to $backup)"
    run mkdir -p "$HOME/.config" "$backup/.config"

    local src name
    for src in "$repo"/.config/*/; do
        name=$(basename "$src")
        if [[ -e $HOME/.config/$name ]]; then
            run mv "$HOME/.config/$name" "$backup/.config/$name"
        fi
        run cp -r "$src" "$HOME/.config/$name"
    done
    for name in .zshrc .p10k.zsh; do
        [[ -f $repo/$name ]] || continue
        [[ -e $HOME/$name ]] && run mv "$HOME/$name" "$backup/$name"
        run cp "$repo/$name" "$HOME/$name"
    done
    ok "configs copied"

    # Scripts must be executable
    if ((DRY)); then run chmod +x "~/.config/hypr/Scripts/*.sh ~/.config/rofi/**/*.sh"; else
        find "$HOME/.config/hypr/Scripts" "$HOME/.config/rofi" -name '*.sh' -exec chmod +x {} +
    fi
    ok "scripts made executable"

    if run "$HOME/.config/hypr/layout-hint/build.sh"; then ok "layout-hint built"; else
        warn "layout-hint did not build: no layout hint next to the text cursor"
    fi

    # Cursor themes (OutLier is the default cursor)
    if [[ -d $repo/.icons ]]; then
        run mkdir -p "$HOME/.local/share/icons"
        run cp -r "$repo/.icons/." "$HOME/.local/share/icons/"
        ok "cursor themes"
    fi
    run mkdir -p "$HOME/.local/state/quickshell"
}

# ---------- Zsh ----------
install_zsh() {
    step "Zsh"
    if [[ ! -d $HOME/.oh-my-zsh ]]; then
        if ((DRY)); then run "install Oh My Zsh (unattended, keeps .zshrc)"; else
            RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
                "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        fi
        ok "Oh My Zsh"
    else
        ok "Oh My Zsh already installed"
    fi
    local p10k="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
    if [[ ! -d $p10k ]]; then
        run git clone --depth 1 https://github.com/romkatv/powerlevel10k.git "$p10k"
        ok "Powerlevel10k"
    fi
    if [[ $(getent passwd "$USER" | cut -d: -f7) != */zsh ]] && ask "Make zsh your login shell?" y; then
        run chsh -s "$(command -v zsh)"
        ok "zsh is the login shell (after you log in again)"
    fi
}

# ---------- Services and leftovers ----------
setup_services() {
    step "Services"
    run sudo systemctl enable --now NetworkManager.service
    run systemctl --user enable --now pipewire.socket pipewire-pulse.socket wireplumber.service
    ok "NetworkManager, PipeWire"

    # GTK apps: dark adw-gtk3 theme, icons and cursor (colors come from matugen)
    if command -v gsettings >/dev/null; then
        run gsettings set org.gnome.desktop.interface color-scheme prefer-dark
        run gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
        run gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark
        run gsettings set org.gnome.desktop.interface cursor-theme OutLier
        ok "GTK theme settings"
    fi

    # Monitor brightness slider talks DDC/CI over i2c: needs the module and the i2c group
    if ask "Enable the monitor brightness slider (loads i2c-dev, adds you to the i2c group)?" y; then
        run sudo sh -c 'echo i2c-dev > /etc/modules-load.d/i2c-dev.conf'
        # Fails right after a kernel upgrade; the module then loads on the next boot
        run sudo modprobe i2c-dev || warn "i2c-dev will load after a reboot"
        getent group i2c >/dev/null || run sudo groupadd i2c
        run sudo usermod -aG i2c "$USER"
        ok "i2c (log out and in again for the group to apply)"
    fi

    # Quickshell is the notification daemon: keep others from grabbing D-Bus
    local unit
    for unit in swaync.service mako.service dunst.service; do
        if systemctl --user cat "$unit" >/dev/null 2>&1; then
            run systemctl --user disable --now "$unit" || true
            run systemctl --user mask "$unit"
            ok "masked $unit (Quickshell shows notifications)"
        fi
    done

    if ask "Set up the SDDM login screen theme (glass)?" n; then
        run sudo pacman -S --needed --noconfirm sddm qt6-svg
        run "$repo/sddm/install-theme.sh"
        run sudo systemctl enable sddm.service
        ok "SDDM"
    fi
}

# ---------- Theme ----------
first_theme() {
    step "Color theme"
    if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
        run "$HOME/.config/hypr/Scripts/set-wall.sh"
        run hyprctl reload
        if ((DRY)); then run "restart Quickshell"; else
            pkill -x qs || true; sleep 0.5; setsid -f qs -d >/dev/null 2>&1
        fi
        ok "wallpaper and colors applied"
    else
        ok "will be generated from the wallpaper when you log in to Hyprland"
    fi
}

if ((PACKAGES)); then install_packages; else warn "skipping packages (--no-packages)"; fi
install_configs
install_zsh
setup_services
first_theme

step "Done"
cat <<EOF
  Log in to Hyprland (or log out and back in). Useful keys:
    Super + /       keybind cheatsheet (you can rebind keys there)
    Super + A       app launcher        Super + I   wallpaper picker
    Super + P       quick settings      Super + M   music
  Your old configs are in: $backup
EOF
