// Keybind cheatsheet and editor (Super + /). Reads the binds and their
// "Group: description" from Hyprland, so it always matches keybinds.lua.
// Type to search, Esc to close. Hover a row and click the pencil to rebind it:
// toggle the modifiers, press a key, save. Custom combos go to
// ~/.config/hypr/keybinds-overrides.lua and Hyprland reloads right away.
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
    property var binds: []        // every bind: { mask, key, desc }
    property var overrides: ({})  // description -> custom combo

    // Editor state
    property string editing: ""   // full description ("Group: desc") of the row being edited
    property var editMods: ({ super: false, ctrl: false, alt: false, shift: false })
    property string editKey: ""   // Hyprland key name
    readonly property int editMask: (editMods.super ? 64 : 0) | (editMods.ctrl ? 4 : 0) | (editMods.alt ? 8 : 0) | (editMods.shift ? 1 : 0)
    readonly property string conflict: {
        if (!editKey) return ""
        const hit = binds.find(b => b.mask === editMask && b.key.toLowerCase() === editKey.toLowerCase() && b.desc !== editing)
        return hit ? hit.desc : ""
    }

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

    // Physical key -> Hyprland key name (works whatever layout is active)
    readonly property var scanKeys: ({
        10: "1", 11: "2", 12: "3", 13: "4", 14: "5", 15: "6", 16: "7", 17: "8", 18: "9", 19: "0",
        20: "minus", 21: "equal", 24: "Q", 25: "W", 26: "E", 27: "R", 28: "T", 29: "Y", 30: "U",
        31: "I", 32: "O", 33: "P", 34: "bracketleft", 35: "bracketright", 38: "A", 39: "S", 40: "D",
        41: "F", 42: "G", 43: "H", 44: "J", 45: "K", 46: "L", 47: "semicolon", 48: "apostrophe",
        49: "grave", 51: "backslash", 52: "Z", 53: "X", 54: "C", 55: "V", 56: "B", 57: "N", 58: "M",
        59: "comma", 60: "period", 61: "slash"
    })

    function hyprKey(e) {
        if (scanKeys[e.nativeScanCode]) return scanKeys[e.nativeScanCode]
        if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F24) return "F" + (e.key - Qt.Key_F1 + 1)
        const named = {}
        named[Qt.Key_Left] = "left"; named[Qt.Key_Right] = "right"; named[Qt.Key_Up] = "up"; named[Qt.Key_Down] = "down"
        named[Qt.Key_Space] = "SPACE"; named[Qt.Key_Tab] = "TAB"; named[Qt.Key_Return] = "Return"; named[Qt.Key_Enter] = "Return"
        named[Qt.Key_Backspace] = "BackSpace"; named[Qt.Key_Delete] = "Delete"; named[Qt.Key_Insert] = "Insert"
        named[Qt.Key_Home] = "Home"; named[Qt.Key_End] = "End"; named[Qt.Key_PageUp] = "Page_Up"; named[Qt.Key_PageDown] = "Page_Down"
        named[Qt.Key_Print] = "Print"
        return named[e.key] ?? ""
    }

    function keyLabel(k) { return keyNames[k] ?? (k.length === 1 ? k.toUpperCase() : k) }

    function startEdit(row) {
        editing = row.group + ": " + row.desc
        const m = {}
        for (const x of ["super", "ctrl", "alt", "shift"]) m[x] = row.mods.map(v => v.toLowerCase()).includes(x)
        editMods = m
        editKey = row.rawKey
        editor.forceActiveFocus()
    }
    function focusEditor() { editor.forceActiveFocus() }
    function cancelEdit() { editing = ""; search.forceActiveFocus() }
    function toggleMod(name) { const m = Object.assign({}, editMods); m[name] = !m[name]; editMods = m }

    function comboString() {
        const parts = []
        if (editMods.super) parts.push("SUPER")
        if (editMods.ctrl) parts.push("CTRL")
        if (editMods.alt) parts.push("ALT")
        if (editMods.shift) parts.push("SHIFT")
        parts.push(editKey)
        return parts.join(" + ")
    }

    function saveEdit() {
        if (!editKey || conflict) return
        const o = Object.assign({}, overrides)
        o[editing] = comboString()
        writeOverrides(o)
    }
    function resetEdit() {
        const o = Object.assign({}, overrides)
        delete o[editing]
        writeOverrides(o)
    }

    function luaStr(v) { return '"' + v.replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"' }
    function writeOverrides(o) {
        let text = "-- Keybind overrides, written by the Quickshell keybind cheatsheet (Super + /).\n"
                 + "-- Safe to edit by hand or delete. Keys are bind descriptions from keybinds.lua.\n"
                 + "return {\n"
        for (const k of Object.keys(o).sort()) text += "    [" + luaStr(k) + "] = " + luaStr(o[k]) + ",\n"
        text += "}\n"
        overrides = o
        overridesFile.setText(text)
    }

    function parseOverrides(text) {
        const o = {}
        const re = /\["((?:[^"\\]|\\.)*)"\]\s*=\s*"((?:[^"\\]|\\.)*)"/g
        let m
        while ((m = re.exec(text)) !== null) o[m[1].replace(/\\(.)/g, "$1")] = m[2].replace(/\\(.)/g, "$1")
        overrides = o
    }

    function mods(mask) {
        const out = []
        if (mask & 64) out.push("Super")
        if (mask & 4) out.push("Ctrl")
        if (mask & 8) out.push("Alt")
        if (mask & 1) out.push("Shift")
        return out
    }

    // Binds with the same description become one row: "Super + ← → ↑ ↓", "Super + 1 … 0"
    function build(list) {
        binds = list.filter(b => b.has_description).map(b => ({ mask: b.modmask, key: b.key, desc: b.description }))
        const rows = {}, order = []
        for (const b of list) {
            if (!b.has_description) continue
            const i = b.description.indexOf(":")
            const group = i > 0 ? b.description.slice(0, i).trim() : "Other"
            const desc = i > 0 ? b.description.slice(i + 1).trim() : b.description
            const id = group + "|" + desc
            if (!rows[id]) { rows[id] = { group, desc, mods: mods(b.modmask), keys: [], count: 0, rawKey: b.key }; order.push(id) }
            rows[id].count++
            const k = keyLabel(b.key)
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
        editing = ""
        overridesFile.reload()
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

    FileView {
        id: overridesFile
        path: Quickshell.env("HOME") + "/.config/hypr/keybinds-overrides.lua"
        atomicWrites: true
        onLoaded: root.parseOverrides(text())
        // After saving: reload Hyprland, then read the binds back
        onSaved: { root.editing = ""; reloadHypr.running = true; search.forceActiveFocus() }
    }
    Process {
        id: reloadHypr
        command: ["hyprctl", "reload"]
        onExited: proc.running = true
    }

    // Invisible key catcher for the editor
    Item {
        id: editor
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { root.cancelEdit(); e.accepted = true; return }
            if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && root.editKey && e.modifiers === Qt.NoModifier && root.editKey !== "Return") {
                root.saveEdit(); e.accepted = true; return
            }
            const k = root.hyprKey(e)
            if (k) { root.editKey = k; e.accepted = true }
        }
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
                BindRow { required property var modelData; row: modelData; sheet: root }
            }
        }
    }
}
