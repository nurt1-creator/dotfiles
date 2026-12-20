// Large clock. Click toggles 24h / 12h.
import QtQuick
import QtQuick.Layouts
import Quickshell

Text {
    id: root
    property bool alt: false
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Layout.leftMargin: 8
    Layout.rightMargin: 8
    text: Qt.formatTime(clock.date, alt ? "h:mm AP" : "HH:mm")
    font.family: Theme.font
    font.pixelSize: Theme.clockSize
    font.bold: true
    color: Theme.text
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.alt = !root.alt }
}
