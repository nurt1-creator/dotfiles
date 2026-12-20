// Small square icon button used across quick settings
import QtQuick
import "../bar"

Rectangle {
    id: btn
    property string icon
    property bool accent: false
    signal clicked()
    implicitWidth: 32; implicitHeight: 32
    radius: Theme.radiusInner
    color: hover.hovered ? Theme.glassSelected : "transparent"
    Behavior on color { ColorAnimation { duration: 150 } }
    Text {
        anchors.centerIn: parent
        text: btn.icon
        font.family: Theme.iconFont; font.pixelSize: 20
        color: btn.accent || hover.hovered ? Theme.primary : Theme.textDim
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: btn.clicked() }
}
