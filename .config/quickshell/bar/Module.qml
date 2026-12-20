// Один модуль: иконка + текст, с кликами и прокруткой.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string icon: ""
    property string text: ""
    property color iconColor: Theme.primary
    property color textColor: Theme.text
    property string iconFamily: Theme.iconFont
    property int iconSize: Theme.iconSize

    readonly property bool hovered: mouse.containsMouse

    signal clicked()
    signal rightClicked()
    signal middleClicked()
    signal scrolledUp()
    signal scrolledDown()

    implicitWidth: row.implicitWidth + Theme.pad * 2
    implicitHeight: 30

    RowLayout {
        id: row
        z: 1
        anchors.centerIn: parent
        spacing: 6

        Text {
            visible: root.icon !== ""
            text: root.icon
            font.family: root.iconFamily
            font.pixelSize: root.iconSize
            color: root.iconColor
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }
        Text {
            visible: root.text !== ""
            text: root.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.bold: true
            color: root.textColor
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }
    }

    // Подсветка при наведении
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.text
        opacity: root.hovered ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            if (m.button === Qt.RightButton) root.rightClicked()
            else if (m.button === Qt.MiddleButton) root.middleClicked()
            else root.clicked()
        }
        onWheel: w => w.angleDelta.y > 0 ? root.scrolledUp() : root.scrolledDown()
    }
}
