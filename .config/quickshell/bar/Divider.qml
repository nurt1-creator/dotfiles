// Тонкая вертикальная черта между группами.
import QtQuick
import QtQuick.Layouts

Rectangle {
    Layout.alignment: Qt.AlignVCenter
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    implicitWidth: 1
    implicitHeight: 18
    color: Theme.outlineVariant
}
