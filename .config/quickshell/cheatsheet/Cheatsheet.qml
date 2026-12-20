// Keybind cheatsheet (Super + /). Reads the binds and their "Group: description"
// from Hyprland, so it always matches keybinds.lua. Type to search, Esc to close.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../bar"

PanelWindow {
    id: root
    property bool open: false
    property var groups: ({})     // group name -> [{ desc, mods: [], keys: [] }]
    property string query: ""

    // Group order, icons and which column they go to
    readonly property var left:  ["Apps", "Menus", "System"]
    readonly property var right: ["Windows", "Workspaces", "Media"]
    readonly property var icons: ({
        Apps: "apps", Menus: "menu", System: "settings", Windows: "select_window",
        Workspaces: "space_dashboard", Media: "music_note"
    })

    readonly property var keyNames: ({
        left: "←", right: "→", up: "↑", down: "↓", BackSpace: "Backspace", TAB: "Tab",
        SPACE: "Space", slash: "/", mouse_down: "Scroll", mouse_up: "Scroll",
        "mouse:272": "Left drag", "mouse:273": "Right drag",
        XF86AudioRaiseVolume: "Vol +", XF86AudioLowerVolume: "Vol −", XF86AudioMute: "Mute",
        XF86AudioMicMute: "Mic mute", XF86MonBrightnessUp: "Bright +", XF86MonBrightnessDown: "Bright −",
        XF86AudioNext: "Next", XF86AudioPrev: "Prev", XF86AudioPlay: "Play", XF86AudioPause: "Pause"
    })

    function mods(mask) {
        const out = []
        if (mask & 64) out.push("Super")
        if (mask & 4) out.push("Ctrl")
        if (mask & 8) out.push("Alt")
        if (mask & 1) out.push("Shift")
        return out
    }

    // Binds with the same description become one row: "Super + ← → ↑ ↓", "Super + 1 … 0"
    function build(binds) {
        const rows = {}, order = []
        for (const b of binds) {
            if (!b.has_description) continue
            const i = b.description.indexOf(":")
            const group = i > 0 ? b.description.slice(0, i).trim() : "Other"
            const desc = i > 0 ? b.description.slice(i + 1).trim() : b.description
            const id = group + "|" + desc
            if (!rows[id]) { rows[id] = { group, desc, mods: mods(b.modmask), keys: [] }; order.push(id) }
            const k = keyNames[b.key] ?? b.key
            if (!rows[id].keys.includes(k)) rows[id].keys.push(k)
        }
        const g = {}
        for (const id of order) {
            const r = rows[id]
            if (r.keys.length > 3 && r.keys.every(k => /^[0-9]$/.test(k)))
                r.keys = [r.keys[0] + " … " + r.keys[r.keys.length - 1]]
            ;(g[r.group] = g[r.group] ?? []).push(r)
        }
        groups = g
    }

    function matches(r) {
        if (!query) return true
        const q = query.toLowerCase()
        return (r.desc + " " + r.mods.join(" ") + " " + r.keys.join(" ")).toLowerCase().includes(q)
    }

    function toggle() {
        if (open) { open = false; return }
        query = ""
        search.text = ""
        proc.running = true
        open = true
    }

    IpcHandler {
        target: "keybinds"
        function toggle(): void { root.toggle() }
    }

    Process {
        id: proc
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: root.build(JSON.parse(text)) }
    }

    // ---------- Fullscreen overlay with the panel in the middle ----------
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-cheatsheet"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: open || panel.opacity > 0
    mask: Region { item: root.open ? catcher : null }

    MouseArea { id: catcher; anchors.fill: parent; onClicked: root.open = false }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: 980
        height: Math.min(parent.height * 0.86, layout.implicitHeight + 28)
        radius: Theme.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder
        clip: true

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.95
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }   // clicks inside don't close it

        ColumnLayout {
            id: layout
            anchors { fill: parent; margins: 14 }
            spacing: 12

            // ---------- Header: title + search ----------
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    Layout.leftMargin: 4
                    text: "keyboard"
                    font.family: Theme.iconFont; font.pixelSize: 22
                    color: Theme.primary
                }
                Text {
                    text: "Keybinds"
                    font.family: Theme.font; font.pixelSize: 16; font.bold: true
                    color: Theme.text
                }
                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 320; implicitHeight: 38
                    radius: Theme.radiusInner
                    color: Theme.glassField

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10
                        Text {
                            text: "search"
                            font.family: Theme.iconFont; font.pixelSize: 18
                            color: Theme.primary
                        }
                        TextInput {
                            id: search
                            Layout.fillWidth: true
                            focus: root.open
                            font.family: Theme.font; font.pixelSize: 13; font.bold: true
                            color: Theme.text
                            selectionColor: Theme.glassSelected
                            clip: true
                            onTextChanged: root.query = text
                            Keys.onEscapePressed: root.open = false

                            Text {
                                visible: !search.text
                                text: "Search"
                                font: search.font
                                color: Theme.textDim
                            }
                        }
                    }
                }
            }

            // ---------- Two columns of group cards ----------
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: columns.implicitHeight
                contentHeight: columns.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                RowLayout {
                    id: columns
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: [root.left, root.right]
                        ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignTop
                            spacing: 12

                            Repeater {
                                model: parent.modelData
                                GroupCard { required property string modelData; name: modelData }
                            }
                        }
                    }
                }
            }

            Text {
                visible: Object.keys(root.groups).every(g => !root.groups[g].some(r => root.matches(r)))
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 8
                text: "Nothing found"
                font.family: Theme.font; font.pixelSize: 13; font.bold: true
                color: Theme.textDim
            }
        }
    }

    // A card with the group title and its rows
    component GroupCard: Rectangle {
        id: card
        property string name
        readonly property var rows: (root.groups[name] ?? []).filter(r => root.matches(r))

        visible: rows.length > 0
        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + 24
        radius: Theme.radiusInner
        color: Theme.glassField

        ColumnLayout {
            id: cardCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 8

            RowLayout {
                spacing: 8
                Layout.bottomMargin: 2
                Text {
                    text: root.icons[card.name] ?? "keyboard"
                    font.family: Theme.iconFont; font.pixelSize: 18
                    color: Theme.primary
                }
                Text {
                    text: card.name
                    font.family: Theme.font; font.pixelSize: 13; font.bold: true
                    color: Theme.primary
                }
            }

            Repeater {
                model: card.rows
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: modelData.desc
                        font.family: Theme.font; font.pixelSize: 12
                        color: Theme.text
                        elide: Text.ElideRight
                    }

                    // Modifiers, a "+", then the keys
                    Repeater {
                        model: modelData.mods
                        KeyChip { required property string modelData; label: modelData }
                    }
                    Text {
                        visible: modelData.mods.length > 0
                        text: "+"
                        font.family: Theme.font; font.pixelSize: 11
                        color: Theme.textDim
                    }
                    Repeater {
                        model: modelData.keys
                        KeyChip { required property string modelData; label: modelData; accent: true }
                    }
                }
            }
        }
    }

    component KeyChip: Rectangle {
        property string label
        property bool accent: false
        implicitWidth: Math.max(26, chipText.implicitWidth + 14)
        implicitHeight: 24
        radius: 6
        color: accent ? Theme.glassSelected : Qt.alpha(Theme.surface, 0.6)
        border.width: 1
        border.color: accent ? Theme.glassBorder : Theme.outlineVariant
        Text {
            id: chipText
            anchors.centerIn: parent
            text: parent.label
            font.family: Theme.font; font.pixelSize: 11; font.bold: true
            color: parent.accent ? Theme.primary : Theme.textDim
        }
    }
}
