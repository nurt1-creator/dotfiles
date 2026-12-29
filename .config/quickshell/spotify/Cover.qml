// Rounded artwork with an icon while there is no picture
import QtQuick
import Quickshell.Widgets
import "../bar"

ClippingRectangle {
    id: root
    property string source
    property string icon: "music_note"
    property int size: 40
    implicitWidth: size; implicitHeight: size
    radius: size > 60 ? Theme.radiusInner : 6
    color: Theme.glassField

    Text {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        text: root.icon
        font.family: Theme.iconFont; font.pixelSize: root.size * 0.5
        color: Theme.primary
    }
    Image {
        id: image
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    }
}
