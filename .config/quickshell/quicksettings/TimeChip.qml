// Time of the night light schedule: ‹ 20:00 ›. Arrows or the mouse wheel move
// it by 15 minutes
import QtQuick
import QtQuick.Layouts
import "../bar"

Rectangle {
    id: chip
    property string which              // "start" / "end"
    property int minutes
    implicitWidth: r.implicitWidth + 4
    implicitHeight: 28
    radius: 6
    color: Theme.glassField
    opacity: NightLight.auto ? 1 : 0.45
    Behavior on opacity { NumberAnimation { duration: Theme.anim } }

    RowLayout {
        id: r
        anchors.centerIn: parent
        spacing: 0
        Text {
            text: "chevron_left"
            leftPadding: 2; rightPadding: 2
            font.family: Theme.iconFont; font.pixelSize: 16
            color: leftHover.hovered ? Theme.primary : Theme.textDim
            HoverHandler { id: leftHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: NightLight.shift(chip.which, -15) }
        }
        Text {
            text: NightLight.fmt(chip.minutes)
            font.family: Theme.font; font.pixelSize: 12; font.bold: true
            color: Theme.text
        }
        Text {
            text: "chevron_right"
            leftPadding: 2; rightPadding: 2
            font.family: Theme.iconFont; font.pixelSize: 16
            color: rightHover.hovered ? Theme.primary : Theme.textDim
            HoverHandler { id: rightHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: NightLight.shift(chip.which, 15) }
        }
    }
    WheelHandler {
        onWheel: e => NightLight.shift(chip.which, e.angleDelta.y > 0 ? 15 : -15)
    }
}
