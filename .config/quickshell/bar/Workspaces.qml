// Рабочие столы: 5 точек всегда, дальше (6, 7…) появляются, когда на них зашли.
// Активный — вытянутая «таблетка» акцентного цвета.
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

RowLayout {
    id: root
    spacing: 7
    Layout.leftMargin: 6
    Layout.rightMargin: 4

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

            // Увеличенная зона клика, чтобы не целиться в 7 пикселей
            Item {
                anchors.centerIn: parent
                width: parent.width + 7; height: 24
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws.wsId + " })") }
            }
        }
    }
}
