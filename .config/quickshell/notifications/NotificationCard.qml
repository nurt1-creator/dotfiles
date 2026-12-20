// One notification: icon/image, app name + time, summary, body, progress, actions.
// Used both by the popups under the bar and by the notification center.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../bar"

Rectangle {
    id: root
    required property int nid
    readonly property var n: Notifs.get(nid)
    property bool inCenter: false
    readonly property bool hovered: hover.hovered
    readonly property bool critical: n?.urgency === NotificationUrgency.Critical

    // Progress value from the "value" hint (volume, brightness, downloads, ...)
    readonly property var progress: n?.hints?.value
    readonly property bool hasProgress: progress !== undefined && progress !== null

    implicitWidth: 420
    implicitHeight: content.implicitHeight + 28
    radius: inCenter ? Theme.radiusInner : Theme.radius
    color: inCenter ? (hovered ? Theme.glassSelected : Theme.glassField) : Theme.glass
    border.width: inCenter ? 0 : 1
    border.color: critical ? Theme.error : Theme.glassBorder
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    function iconSource() {
        if (!n) return ""
        const img = n.image || ""
        if (img !== "") return img.startsWith("/") ? "file://" + img : img
        const ic = n.appIcon || ""
        if (ic.startsWith("/")) return "file://" + ic
        if (ic.startsWith("file://") || ic.startsWith("image://")) return ic
        // Icon theme name; "" if the theme does not have it (a glyph is shown instead)
        const name = ic || n.desktopEntry || ""
        return name ? Quickshell.iconPath(name, true) : ""
    }

    function ago() {
        const t = Notifs.times[nid]; if (!t) return ""
        const s = Math.floor((clock.date - t) / 1000)
        if (s < 60) return "now"
        if (s < 3600) return Math.floor(s / 60) + "m ago"
        return Qt.formatTime(t, "HH:mm")
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    HoverHandler { id: hover }
    TapHandler { onTapped: Notifs.activate(root.nid) }

    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 12

        ClippingRectangle {
            id: iconBox
            Layout.alignment: Qt.AlignTop
            implicitWidth: 42; implicitHeight: 42
            radius: Theme.radiusInner
            readonly property string src: root.iconSource()
            color: src ? "transparent" : Theme.glassSelected
            IconImage { anchors.fill: parent; visible: iconBox.src !== ""; source: iconBox.src; asynchronous: true }
            Text {
                anchors.centerIn: parent
                visible: iconBox.src === ""
                text: root.critical ? "priority_high" : "notifications"
                font.family: Theme.iconFont; font.pixelSize: 22
                color: root.critical ? Theme.error : Theme.primary
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    Layout.fillWidth: true
                    text: (root.n?.appName || "Notification") + "  ·  " + root.ago()
                    font.family: Theme.font; font.pixelSize: 11
                    color: Theme.textDim
                    elide: Text.ElideRight
                }
                // Close button
                Rectangle {
                    implicitWidth: 22; implicitHeight: 22
                    radius: 6
                    color: closeHover.hovered ? Theme.glassSelected : "transparent"
                    opacity: root.hovered ? 1 : 0.5
                    Text {
                        anchors.centerIn: parent
                        text: "close"
                        font.family: Theme.iconFont; font.pixelSize: 16
                        color: closeHover.hovered ? Theme.primary : Theme.textDim
                    }
                    HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Notifs.dismiss(root.nid) }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.n?.summary ?? ""
                font.family: Theme.font; font.pixelSize: 13; font.bold: true
                color: root.critical ? Theme.error : Theme.text
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.n?.body ?? ""
                textFormat: Text.StyledText
                font.family: Theme.font; font.pixelSize: 12
                color: Theme.textDim
                wrapMode: Text.Wrap
                maximumLineCount: root.inCenter ? 6 : 3
                elide: Text.ElideRight
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            // Progress bar ("value" hint)
            Rectangle {
                visible: root.hasProgress
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 5
                radius: 2.5
                color: Theme.glassField
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, (root.progress ?? 0) / 100))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.primary
                    Behavior on width { NumberAnimation { duration: 150 } }
                }
            }

            // Action buttons (except the default action, which is the click on the card)
            RowLayout {
                readonly property var acts: (root.n?.actions ?? []).filter(a => a.identifier !== "default")
                visible: acts.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 6
                Repeater {
                    model: parent.acts
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 28
                        radius: Theme.radiusInner
                        color: actHover.hovered ? Theme.glassSelected : Theme.glassField
                        Text {
                            anchors.centerIn: parent
                            text: modelData.text
                            font.family: Theme.font; font.pixelSize: 12; font.bold: true
                            color: actHover.hovered ? Theme.primary : Theme.text
                        }
                        HoverHandler { id: actHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: { modelData.invoke(); if (!root.n?.resident) Notifs.dismiss(root.nid) } }
                    }
                }
            }
        }
    }
}
