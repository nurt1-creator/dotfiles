// Workspaces: as many dots as fit the width of the right half of the pill,
// so both sides look symmetric (at least 5; more appear if a higher one is in use).
// The active one stretches into an accent-colored pill.
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

RowLayout {
    id: root
    spacing: 7

    // Width to fill (the right half of the pill); set by Bar.qml
    property real targetWidth: 0

    readonly property int dot: 7
    readonly property int activeExtra: 15   // active pill is 22px instead of 7px
    readonly property int fitting: Math.floor((targetWidth - activeExtra + spacing) / (dot + spacing))
    readonly property int maxAuto: 10   // keybinds cover workspaces 1-10
    readonly property int count: Math.max(5, Math.min(maxAuto, fitting), Hyprland.focusedWorkspace?.id ?? 0,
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
            implicitWidth: active ? root.dot + root.activeExtra : root.dot
            implicitHeight: root.dot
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
