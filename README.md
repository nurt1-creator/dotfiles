<div align="center">

# Hyprland dotfiles

**Hyprland · Quickshell · matugen · rofi** on Arch Linux

One glass island at the top, one accent color taken from the wallpaper, the same rounded corners everywhere.

**English** · [Русский](README.ru.md)

![Last Commit](https://img.shields.io/github/last-commit/nurt1-creator/dotfiles?style=flat-square)
![License](https://img.shields.io/github/license/nurt1-creator/dotfiles?style=flat-square)

![Desktop](screenshots/desktop.jpg)

</div>

## Screenshots

| Quick settings | Keybind cheatsheet |
|:-:|:-:|
| ![Quick settings](screenshots/quicksettings.jpg) | ![Keybind cheatsheet](screenshots/cheatsheet.jpg) |
| **App launcher** | **Power menu** |
| ![App launcher](screenshots/launcher.jpg) | ![Power menu](screenshots/powermenu.jpg) |
| **Wallpaper picker** | |
| ![Wallpaper picker](screenshots/wallpaper.jpg) | |

## Features

- **Bar (Quickshell).** A single centered pill: workspaces, the clock in the exact center, volume, notifications, a system monitor (hover it for CPU, RAM, disk and temperature) and the tray.
- **Colors from the wallpaper.** Pick a wallpaper and [matugen](https://github.com/InioX/matugen) recolors everything: the bar, widgets, rofi, kitty, window borders and the lock screen. There is only one accent color.
- **Glass everywhere.** Translucent panels with blur, the same corner radius (14 outside, 10 inside) in Hyprland, Quickshell and rofi.
- **Notifications (Quickshell).** Popups slide out from under the bar; the notification center floats in the middle of the screen. Do Not Disturb with a right click on the bell.
- **Quick settings.** Network, Bluetooth (if present), Do Not Disturb, microphone, night light, volume sliders and audio device switching.
- **GTK and Qt apps.** `adw-gtk3-dark` plus a matugen-generated `gtk.css` (GTK 3, GTK 4, libadwaita), and qt6ct plus a KDE color scheme for Qt and KDE apps such as Dolphin. They follow the wallpaper colors, like everything else.
- **Monitor brightness.** A slider in quick settings that talks to the monitor over DDC/CI (needs `i2c-tools`; the installer sets up the i2c group).
- **Night light.** Warmth slider and an automatic schedule you can change (by default 20:00–07:00), via hyprsunset.
- **Music widget.** Cover, track info, a seekable progress bar and controls for any MPRIS player (Spotify, the browser, mpv…).
- **On-screen indicators.** Volume (the border of the pill fills up like a ring) and keyboard layout.
- **Keybind cheatsheet with an editor.** `Super + /` shows every keybind; hover a row and click the pencil to change it.
- **Wallpaper picker.** Big preview and a strip of wallpapers (`Super + I`). Press `Tab` to search [Wallhaven](https://wallhaven.cc) or live (video) wallpapers from [MotionBGs](https://motionbgs.com) and set one; the downloaded file is deleted when you switch to another one.
- **rofi menus** in the same style: apps, windows, screenshots, clipboard history with image previews, power menu.
- **Spotify window** (`Super + G`, needs Premium): liked songs, playlists, search and queue, without the official app or a browser. Sound comes from [Spotify Soloist](https://developer.spotify.com/documentation/soloist). Optional: run `~/.config/quickshell/spotify/spotify-setup.sh` and follow its steps.
- **Firefox start page** with the current wallpaper and its colors: clock, links and search in one glass panel. To use it, set `file:///home/YOUR_USER/.config/startpage/index.html` as the home page in the Firefox settings.
- **Lock screen** (hyprlock) with the blurred wallpaper.

## Installation

> Arch Linux (or Arch-based). Your current configs are moved to `~/.config-backup-<date>` first, nothing is deleted.

```bash
git clone https://github.com/nurt1-creator/dotfiles ~/dotfiles
cd ~/dotfiles
./install.sh            # add --dry-run to only see what it would do
```

The script installs the packages (everything from the official repositories, plus the Material Symbols font from the AUR via yay), copies the configs, sets up Oh My Zsh with Powerlevel10k, NetworkManager and PipeWire, and optionally the SDDM login theme. Then log in to Hyprland.

| Option | What it does |
|---|---|
| `--dry-run` | print every step, change nothing |
| `--yes` | accept the defaults, no questions |
| `--no-packages` | only copy the configs |

## Keybinds

Press **`Super + /`** to see all of them. The main ones:

| Keys | Action |
|---|---|
| `Super + A` | App launcher |
| `Super + Tab` | Window switcher |
| `Super + T` / `F` / `D` / `C` | Terminal / browser / files / code editor |
| `Super + Q` | Close window |
| `Super + W` | Toggle floating |
| `Super + 1 … 0` | Go to workspace (`+ Shift` moves the window there) |
| `Super + P` | Quick settings (or click the volume in the bar) |
| `Super + M` | Music |
| `Super + N` | Notification center |
| `Super + G` | Spotify |
| `Super + I` | Wallpaper picker |
| `Super + V` | Clipboard history |
| `Super + U` | System updates (pacman, AUR, Flatpak) |
| `Super + S` | Screenshot |
| `Super + Shift + S` | Copy text from the screen (OCR, English and Russian) |
| `Super + R` / `Super + Shift + R` | Record the screen / an area (press again to stop) |
| `Super + .` | Emoji and symbols |
| `Super + Shift + C` | Color picker |
| `Super + L` | Lock screen |
| `Super + Backspace` | Power menu |
| `Super + Space` | Switch keyboard layout |

Also: the layout name shows up next to the text cursor, the screen locks after 15 minutes of inactivity (off after 20; the "Stay awake" tile in quick settings pauses this), and the SDDM login screen follows the wallpaper (`sddm/install-theme.sh`).

## Customization

- **Wallpapers:** put images into `~/.config/hypr/image/` and pick them with `Super + I`. The colors follow automatically.
- **Keybinds:** change them in the cheatsheet (`Super + /`, pencil). Custom combos are saved in `~/.config/hypr/keybinds-overrides.lua`; the defaults live in `keybinds.lua`.
- **Monitor:** `~/.config/hypr/monitors.lua` (other monitors get their native resolution automatically).
- **Colors:** templates are in `~/.config/matugen/templates/`.

## Layout

```
.config/
├── hypr/          Hyprland (Lua config), hyprlock, scripts
├── quickshell/    bar, notifications, OSDs, quick settings, music,
│                  cheatsheet, wallpaper picker
├── matugen/       color templates for everything
├── rofi/          launcher, screenshot, clipboard, power menu
└── kitty/ …       terminal and other apps
install.sh         installer
sync.sh            copies the live configs from ~/.config into the repository
```

## Old version

The previous setup (Waybar, swaync, pywal) is kept in the [`v1.0`](https://github.com/nurt1-creator/dotfiles/tree/v1.0) tag and branch.

## License

[GPL-3.0](LICENSE)
