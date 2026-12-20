// Всплывающая панель мониторинга: CPU, память, диск, температура.
import QtQuick
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root
    property bool open: false
    readonly property bool hovered: hover.hovered

    implicitWidth: 260
    implicitHeight: col.implicitHeight + 28
    radius: Theme.radius
    color: Theme.surface
    border.width: 1
    border.color: Theme.outlineVariant

    // Плавное появление: выезжает сверху и проявляется
    opacity: open ? 1 : 0
    visible: opacity > 0
    transform: Translate { y: root.open ? 0 : -8; Behavior on y { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } } }
    Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    Behavior on color { ColorAnimation { duration: Theme.anim * 2 } }

    HoverHandler { id: hover }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    component Row: ColumnLayout {
        property string icon
        property string label
        property string value
        property real fraction
        property bool alarm: false
        Layout.fillWidth: true
        spacing: 5

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text { text: icon; font.family: Theme.iconFont; font.pixelSize: 17; color: alarm ? Theme.error : Theme.primary }
            Text { text: label; font.family: Theme.font; font.pixelSize: 12; color: Theme.textDim; Layout.fillWidth: true }
            Text { text: value; font.family: Theme.font; font.pixelSize: 12; font.bold: true; color: alarm ? Theme.error : Theme.text }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 5
            radius: 2.5
            color: Theme.surfaceHigh
            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, fraction))
                height: parent.height
                radius: parent.radius
                color: alarm ? Theme.error : Theme.primary
                Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
            }
        }
    }

    ColumnLayout {
        id: col
        anchors { fill: parent; margins: 14 }
        spacing: 12

        Text {
            text: { const s = Qt.locale("ru_RU").toString(clock.date, "dddd, d MMMM"); return s.charAt(0).toUpperCase() + s.slice(1) }
            font.family: Theme.font; font.pixelSize: 13; font.bold: true
            color: Theme.text
            Layout.bottomMargin: 2
        }
        Row { icon: "memory";            label: "CPU";         value: Stats.cpu + "%";  fraction: Stats.cpu / 100;     alarm: Stats.cpu >= 90 }
        Row { icon: "memory_alt";        label: "Память";      value: Stats.memGb.toFixed(1) + " / " + Stats.memTotalGb.toFixed(0) + " Gb"
              fraction: Stats.memPct / 100; alarm: Stats.memPct >= 90 }
        Row { icon: "hard_drive";        label: "Диск /";      value: Stats.diskText;   fraction: Stats.diskPct / 100; alarm: Stats.diskPct >= 90 }
        Row { icon: "device_thermostat"; label: "Температура"; value: Stats.temp + "°C"; fraction: Stats.temp / 100;    alarm: Stats.temp >= 80 }
    }
}
