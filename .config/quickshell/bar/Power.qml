// Кнопка питания — открывает меню питания rofi.
import QtQuick
import Quickshell

Module {
    icon: "power_settings_new"
    iconColor: Theme.error
    onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/rofi/powermenu/powermenu.sh"])
}
