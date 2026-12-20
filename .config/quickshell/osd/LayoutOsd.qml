// Keyboard layout OSD: a small glass pill that slides out from under the bar
// whenever the layout changes (any way: keybind, hyprctl, ...).
// Not a notification, so it never lands in the notification center.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../bar"

PanelWindow {
    id: root

    property var layouts: []      // layout codes from the config, e.g. ["us", "ru"]
    property string current: ""   // code of the active layout
    property bool shown: false

    // "English (US)" -> "us", "Russian" -> "ru"
    readonly property var codes: ({
        "english": "us", "russian": "ru", "ukrainian": "ua", "german": "de",
        "french": "fr", "spanish": "es", "japanese": "jp", "kazakh": "kz"
    })
    readonly property var labels: ({ "us": "EN", "gb": "EN" })
    readonly property var names: ({
        "us": "English", "gb": "English", "ru": "Russian", "ua": "Ukrainian",
        "de": "German", "fr": "French", "es": "Spanish", "jp": "Japanese", "kz": "Kazakh"
    })

    function codeOf(keymap) {
        const k = keymap.toLowerCase()
        for (const name in codes) if (k.startsWith(name)) return codes[name]
        return k.slice(0, 2)
    }
    function label(code) { return labels[code] ?? code.toUpperCase() }

    function show(code) {
        if (code === current && shown) { hideTimer.restart(); return }
        current = code
        shown = true
        hideTimer.restart()
    }

    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name !== "activelayout") return
            const code = root.codeOf(e.data.split(",").slice(1).join(","))
            // several keyboard devices report the same change: show it once
            if (code !== root.current || !root.shown) root.show(code)
        }
    }

    // Layouts and the active one at startup (no OSD here)
    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const kb = JSON.parse(text).keyboards
                const main = kb.find(k => k.main) ?? kb[0]
                if (!main) return
                root.layouts = main.layout.split(",").map(s => s.trim())
                root.current = root.codeOf(main.active_keymap)
            }
        }
    }

    Timer { id: hideTimer; interval: 1200; onTriggered: root.shown = false }

    // ---------- Window: right under the bar, takes no space, no input ----------
    anchors.top: true
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: 90
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    mask: Region {}
    visible: shown || pill.y > -pill.height

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        // Slides down from under the bar, then back up
        y: root.shown ? 8 : -height - 4
        Behavior on y { NumberAnimation { duration: 320; easing.type: root.shown ? Easing.OutBack : Easing.InCubic } }
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        implicitWidth: row.implicitWidth + 24
        implicitHeight: 56
        radius: Theme.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 12

            // Keyboard icon
            Rectangle {
                implicitWidth: 34; implicitHeight: 34
                radius: Theme.radiusInner
                color: Theme.glassSelected
                Text {
                    anchors.centerIn: parent
                    text: "keyboard"
                    font.family: Theme.iconFont; font.pixelSize: 20
                    color: Theme.primary
                }
            }

            // Active layout: big code + full name
            ColumnLayout {
                spacing: 0
                Text {
                    text: root.label(root.current)
                    font.family: Theme.font; font.pixelSize: 17; font.bold: true
                    color: Theme.text
                }
                Text {
                    text: root.names[root.current] ?? root.current
                    font.family: Theme.font; font.pixelSize: 11
                    color: Theme.textDim
                }
            }

            Rectangle { implicitWidth: 1; implicitHeight: 26; color: Theme.outlineVariant; Layout.leftMargin: 4; Layout.rightMargin: 4 }

            // All layouts, the active one highlighted
            Repeater {
                model: root.layouts
                Rectangle {
                    required property string modelData
                    readonly property bool active: modelData === root.current
                    implicitWidth: chip.implicitWidth + 16
                    implicitHeight: 26
                    radius: Theme.radiusInner
                    color: active ? Theme.primary : Theme.glassField
                    Behavior on color { ColorAnimation { duration: Theme.anim } }
                    Text {
                        id: chip
                        anchors.centerIn: parent
                        text: root.label(parent.modelData)
                        font.family: Theme.font; font.pixelSize: 12; font.bold: true
                        color: parent.active ? Theme.onPrimary : Theme.textDim
                        Behavior on color { ColorAnimation { duration: Theme.anim } }
                    }
                }
            }
        }
    }
}
