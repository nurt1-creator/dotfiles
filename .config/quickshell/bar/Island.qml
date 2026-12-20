// «Остров» — скруглённый блок с рамкой акцентного цвета, внутри модули в ряд.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    default property alias content: row.data
    property int spacing: 0

    implicitWidth: row.implicitWidth + Theme.pad * 2
    implicitHeight: Theme.islandHeight
    radius: Theme.radius
    color: Theme.surfaceHigh
    border.width: 1
    border.color: Theme.primary

    Behavior on color        { ColorAnimation { duration: Theme.anim * 2 } }
    Behavior on border.color { ColorAnimation { duration: Theme.anim * 2 } }
    Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: root.spacing
    }
}
