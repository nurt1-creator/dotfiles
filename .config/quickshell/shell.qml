// Quickshell entry point. Run: qs -d   (restart: ~/.config/hypr/Scripts/reload_bar.sh)
import QtQuick
import Quickshell
import "bar"
import "wallpaper"
import "notifications"
import "osd"
import "cheatsheet"
import "music"
import "quicksettings"
import "spotify"

ShellRoot {
    // One bar per monitor
    Variants {
        model: Quickshell.screens
        Bar { required property var modelData; screen: modelData }
    }

    // Wallpaper picker (opened with Super+I)
    WallpaperPicker {}

    // Notifications: popups under the bar + floating notification center
    Popups {}
    Center {}

    // OSDs under the bar: keyboard layout and volume
    LayoutOsd {}
    VolumeOsd {}

    // Keybind cheatsheet (Super + /)
    Cheatsheet {}

    // Music widget (Super + M)
    Music {}

    // Spotify window (Super + G)
    SpotifyWindow {}

    // Quick settings (click the volume in the bar, or Super + P)
    QuickSettings {}
}
