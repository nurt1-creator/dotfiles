// Workspaces: 5 dots are always shown; 6, 7, ... appear while in use.
// The active one stretches into an accent-colored pill.
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

RowLayout {
    id: root
    spacing: 7

    readonly property int base: 5
    readonly property int count: Math.max(base, Hyprland.focusedWorkspace?.id ?? 0,
        ...Hyprland.workspaces.values.filter(w => w.id > 0 && w.toplevels.values.length > 0).map(w => w.id))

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
            implicitWidth: active ? 22 : 7
            implicitHeight: 7
            radius: 3.5
            color: active ? Theme.primary
                 : urgent ? Theme.error
                 : hover.hovered ? Theme.text
                 : occupied ? Theme.textDim
                 : Theme.outlineVariant

            Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: Theme.anim } }

            // Larger click area so you don't have to aim at 7 pixels
            Item {
                anchors.centerIn: parent
                width: parent.width + 7; height: 24
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws.wsId + " })") }
            }
        }
    }
}
