// Thin slider: progress and volume. `value` is 0..1; `moved` fires while dragging,
// `released` once at the end.
import QtQuick
import "../bar"

Item {
    id: root
    property real value: 0
    readonly property bool dragging: area.pressed
    readonly property real shown: dragging ? area.frac : Math.max(0, Math.min(1, value))
    signal moved(real value)
    signal released(real value)
    implicitHeight: 16

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 4; radius: 2
        color: Theme.glassField
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * root.shown; height: 4; radius: 2
        color: Theme.primary
    }
    Rectangle {
        x: parent.width * root.shown - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: area.containsMouse || area.pressed ? 12 : 0
        height: width; radius: width / 2
        color: Theme.primary
        Behavior on width { NumberAnimation { duration: 120 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property real frac: 0
        function at(x) { return Math.max(0, Math.min(1, x / width)) }
        onPressed: e => { frac = at(e.x); root.moved(frac) }
        onPositionChanged: e => { if (pressed) { frac = at(e.x); root.moved(frac) } }
        onReleased: root.released(frac)
    }
}
