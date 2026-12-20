// Воркспейсы 1–6 (всегда видны). Активный — широкая «таблетка» с иконкой Arch.
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

Island {
    id: root
    spacing: 6
    readonly property int count: 6

    Repeater {
        model: root.count

        Rectangle {
            id: ws
            required property int index
            readonly property int wsId: index + 1
            readonly property var hw: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
            readonly property bool active: Hyprland.focusedWorkspace?.id === wsId
            readonly property bool occupied: hw !== null && hw.toplevels.values.length > 0
            readonly property bool urgent: hw?.urgent ?? false

            Layout.alignment: Qt.AlignVCenter
            implicitWidth: active ? 34 : 18
            implicitHeight: 18
            radius: 9
            color: active ? Theme.primary
                 : urgent ? Theme.error
                 : hover.hovered ? Qt.alpha(Theme.primary, 0.3) : "transparent"

            Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: Theme.anim } }

            Text {
                anchors.centerIn: parent
                text: ws.active ? "󰣇" : "●"
                font.family: "CaskaydiaCove Nerd Font"
                font.pixelSize: ws.active ? 14 : (ws.occupied ? 10 : 7)
                color: ws.active ? Theme.onPrimary : ws.occupied ? Theme.text : Theme.outline
                Behavior on color { ColorAnimation { duration: Theme.anim } }
            }

            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws.wsId + " })") }
        }
    }
}
