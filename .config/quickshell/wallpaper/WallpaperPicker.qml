// Wallpaper picker (Super+I -> `qs ipc call wallpaper toggle`).
// Big preview of the selected wallpaper + a strip of rounded cards at the bottom.
// Left/Right or wheel: browse · Enter or double click: apply · Esc or click outside: close
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../bar"

PanelWindow {
    id: root

    readonly property string folder: Quickshell.env("HOME") + "/.config/hypr/image"
    property bool open: false
    property string current: ""          // path of the wallpaper in use

    function show() {
        currentProc.running = true
        open = true
    }
    function hide() { open = false }
    function apply() {
        const path = files.get(strip.currentIndex, "filePath")
        if (path) Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/Scripts/set-wall.sh", path])
        hide()
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.open ? root.hide() : root.show() }
    }

    // Which wallpaper is in use right now
    Process {
        id: currentProc
        command: ["readlink", "-f", Quickshell.env("HOME") + "/.cache/current_wall"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.current = text.trim()
                for (let i = 0; i < files.count; i++)
                    if (files.get(i, "filePath") === root.current) { strip.positionViewAtIndex(i, ListView.Center); strip.currentIndex = i; break }
            }
        }
    }

    FolderListModel {
        id: files
        folder: "file://" + root.folder
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.PNG"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    // Fullscreen overlay that takes the keyboard while open; stays mapped
    // until the fade-out finishes
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    visible: open || backdrop.opacity > 0

    // Dimmed, blurred backdrop (blur comes from the Hyprland layer rule)
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.alpha(Theme.surface, 0.55)
        opacity: root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent; onClicked: root.hide() }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: backdrop.opacity
        scale: 0.96 + 0.04 * backdrop.opacity
        focus: root.open

        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) root.hide()
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.apply()
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_H) strip.decrementCurrentIndex()
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) strip.incrementCurrentIndex()
            else return
            e.accepted = true
        }

        // ---------- Big preview ----------
        ClippingRectangle {
            id: preview
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.08 }
            width: parent.width * 0.62
            height: width * 9 / 16
            radius: Theme.radius
            color: Theme.glassField
            border.width: 1
            border.color: Theme.glassBorder

            Image {
                id: big
                anchors.fill: parent
                source: strip.currentIndex >= 0 ? "file://" + files.get(strip.currentIndex, "filePath") : ""
                sourceSize.width: 1600
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
            }

            MouseArea { anchors.fill: parent; onDoubleClicked: root.apply() }
        }

        // File name under the preview
        Text {
            anchors { horizontalCenter: preview.horizontalCenter; top: preview.bottom; topMargin: 14 }
            text: strip.currentIndex >= 0 ? files.get(strip.currentIndex, "fileBaseName") : ""
            font.family: Theme.font
            font.pixelSize: 15
            font.bold: true
            color: Theme.text
        }

        // ---------- Strip of cards ----------
        ListView {
            id: strip
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: parent.height * 0.06 }
            height: 170
            orientation: ListView.Horizontal
            spacing: 18
            model: files
            clip: false
            focus: false
            // Keep the selected card in the middle of the screen
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: width / 2 - 120
            preferredHighlightEnd: width / 2 + 120
            highlightMoveDuration: Theme.anim

            WheelHandler {
                onWheel: e => e.angleDelta.y > 0 || e.angleDelta.x > 0 ? strip.decrementCurrentIndex() : strip.incrementCurrentIndex()
            }

            delegate: Item {
                id: card
                required property int index
                required property string filePath
                readonly property bool selected: ListView.isCurrentItem
                readonly property bool inUse: filePath === root.current

                width: 240
                height: strip.height

                ClippingRectangle {
                    id: thumb
                    anchors.centerIn: parent
                    width: 240
                    height: 135
                    radius: Theme.radiusInner
                    color: Theme.surfaceHigh
                    scale: card.selected ? 1.12 : (hover.hovered ? 1.04 : 0.94)
                    opacity: card.selected ? 1 : 0.7
                    Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutBack } }
                    Behavior on opacity { NumberAnimation { duration: Theme.anim } }

                    Image {
                        anchors.fill: parent
                        source: "file://" + card.filePath
                        sourceSize: Qt.size(480, 270)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }

                    // Accent frame on the selected card
                    Rectangle {
                        anchors.fill: parent
                        radius: thumb.radius
                        color: "transparent"
                        border.width: card.selected ? 3 : 1
                        border.color: card.selected ? Theme.primary : Qt.alpha(Theme.text, 0.15)
                        Behavior on border.color { ColorAnimation { duration: Theme.anim } }
                    }

                    // "Current" badge on the wallpaper in use
                    Rectangle {
                        visible: card.inUse
                        anchors { top: parent.top; left: parent.left; margins: 8 }
                        width: badge.implicitWidth + 14
                        height: 20
                        radius: 10
                        color: Theme.primary
                        Text {
                            id: badge
                            anchors.centerIn: parent
                            text: "Current"
                            font.family: Theme.font
                            font.pixelSize: 10
                            font.bold: true
                            color: Theme.onPrimary
                        }
                    }
                }

                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: strip.currentIndex = card.index
                    onDoubleTapped: { strip.currentIndex = card.index; root.apply() }
                }
            }
        }
    }
}
