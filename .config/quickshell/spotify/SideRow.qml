// Row in the left column: liked songs, queue or a playlist
import QtQuick
import QtQuick.Layouts
import "../bar"

Rectangle {
    id: root
    property string title
    property string icon: "queue_music"
    property string image
    property bool active: false      // its tracks are open
    signal clicked()

    width: parent?.width ?? 0
    implicitHeight: 46
    radius: Theme.radiusInner
    color: active ? Theme.glassSelected : hover.hovered ? Qt.alpha(Theme.glassSelected, 0.1) : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors { fill: parent; leftMargin: 6; rightMargin: 10 }
        spacing: 10
        Cover { size: 34; icon: root.icon; source: root.image }
        Text {
            Layout.fillWidth: true
            text: root.title
            textFormat: Text.PlainText
            font.family: Theme.font; font.pixelSize: 12; font.bold: true
            color: root.active ? Theme.primary : Theme.text
            elide: Text.ElideRight
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.clicked() }
}
