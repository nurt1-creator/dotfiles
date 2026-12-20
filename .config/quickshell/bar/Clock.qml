// Часы. Клик — переключить 24ч / 12ч, при наведении — дата.
import QtQuick
import Quickshell

Module {
    id: root
    property bool alt: false
    property bool hovered: false

    SystemClock { id: clock; precision: SystemClock.Minutes }

    icon: "schedule"
    text: hovered ? Qt.formatDate(clock.date, "dd MMMM yyyy")
        : Qt.formatTime(clock.date, alt ? "hh:mm AP" : "HH:mm")

    onClicked: alt = !alt

    HoverHandler { onHoveredChanged: root.hovered = hovered }
}
