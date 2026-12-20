// Заголовок активного окна; прячется на пустом воркспейсе.
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

Island {
    id: root
    readonly property var win: Hyprland.activeToplevel
    readonly property bool show: win !== null && win.workspace === Hyprland.focusedWorkspace && win.title !== ""

    opacity: show ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.anim } }

    Text {
        text: root.show ? root.win.title : ""
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.bold: true
        color: Theme.text
        elide: Text.ElideRight
        Layout.maximumWidth: 320
    }
}
