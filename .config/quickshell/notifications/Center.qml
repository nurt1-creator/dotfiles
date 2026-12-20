// Notification center: a floating glass panel in the middle of the screen,
// styled like the app launcher. Opened from the bell on the bar.
// Esc or a click outside closes it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../bar"

PanelWindow {
    id: root
    readonly property bool open: Notifs.centerOpen

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notification-center"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: open || panel.opacity > 0
    mask: Region { item: root.open ? catcher : null }

    // Click outside the panel closes it
    MouseArea { id: catcher; anchors.fill: parent; onClicked: Notifs.centerOpen = false }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: 480
        height: Math.min(640, layout.implicitHeight + 28)
        radius: Theme.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.95
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }   // swallow clicks so they don't close the panel

        focus: root.open
        Keys.onEscapePressed: Notifs.centerOpen = false

        ColumnLayout {
            id: layout
            anchors { fill: parent; margins: 14 }
            spacing: 12

            // ---------- Header ----------
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                spacing: 6

                Text {
                    text: "Notifications"
                    font.family: Theme.font; font.pixelSize: 16; font.bold: true
                    color: Theme.text
                }
                Rectangle {
                    visible: Notifs.count > 0
                    implicitWidth: countText.implicitWidth + 12; implicitHeight: 20
                    radius: 10
                    color: Theme.glassSelected
                    Text { id: countText; anchors.centerIn: parent; text: Notifs.count
                           font.family: Theme.font; font.pixelSize: 11; font.bold: true; color: Theme.primary }
                }
                Item { Layout.fillWidth: true }

                HeaderButton {
                    icon: Notifs.dnd ? "notifications_off" : "notifications_active"
                    label: "Do not disturb"
                    active: Notifs.dnd
                    onClicked: Notifs.dnd = !Notifs.dnd
                }
                HeaderButton {
                    icon: "delete_sweep"
                    label: "Clear all"
                    enabled: Notifs.count > 0
                    onClicked: Notifs.clearAll()
                }
            }

            // ---------- List ----------
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 540)
                visible: Notifs.count > 0
                clip: true
                spacing: 6
                model: Notifs.history
                boundsBehavior: Flickable.StopAtBounds

                delegate: NotificationCard { width: list.width; inCenter: true }

                remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 180 } }
                displaced: Transition {
                    NumberAnimation { properties: "y"; duration: 250; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; to: 1; duration: 150 }
                }
            }

            // ---------- Empty state (centered in the panel) ----------
            Item {
                visible: Notifs.count === 0
                Layout.fillWidth: true
                Layout.preferredHeight: empty.implicitHeight + 40

                Column {
                    id: empty
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Notifs.dnd ? "notifications_off" : "notifications"
                        font.family: Theme.iconFont; font.pixelSize: 40
                        color: Theme.outline
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Notifs.dnd ? "Do not disturb is on" : "No notifications"
                        font.family: Theme.font; font.pixelSize: 13; font.bold: true
                        color: Theme.textDim
                    }
                }
            }
        }
    }

    // Small icon button with a tooltip-like label on hover
    component HeaderButton: Rectangle {
        id: btn
        property string icon
        property string label
        property bool active: false
        signal clicked()

        implicitWidth: 34; implicitHeight: 34
        radius: Theme.radiusInner
        opacity: enabled ? 1 : 0.4
        color: active ? Theme.primary : h.hovered ? Theme.glassSelected : Theme.glassField
        Behavior on color { ColorAnimation { duration: Theme.anim } }

        Text {
            anchors.centerIn: parent
            text: btn.icon
            font.family: Theme.iconFont; font.pixelSize: 18
            color: btn.active ? Theme.onPrimary : h.hovered ? Theme.primary : Theme.text
        }
        HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: btn.clicked() }
    }
}
