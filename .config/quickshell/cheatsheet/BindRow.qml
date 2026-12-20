// One cheatsheet row: description + combo. Turns into the editor when the
// pencil is clicked: toggle modifiers, press a key, save / reset / cancel.
import QtQuick
import QtQuick.Layouts
import "../bar"

ColumnLayout {
    id: line
    property var row
    property var sheet           // the Cheatsheet window
    readonly property string full: row.group + ": " + row.desc
    readonly property bool isEditing: sheet.editing === full
    readonly property bool editable: row.count === 1
    readonly property bool custom: sheet.overrides[full] !== undefined
    Layout.fillWidth: true
    spacing: 4

    HoverHandler { id: rowHover }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        // Dot for combos changed from the default
        Rectangle {
            visible: line.custom
            implicitWidth: 6; implicitHeight: 6; radius: 3
            color: Theme.primary
        }
        Text {
            Layout.fillWidth: true
            text: line.row.desc
            font.family: Theme.font; font.pixelSize: 12
            color: line.isEditing ? Theme.primary : Theme.text
            elide: Text.ElideRight
        }

        // Pencil (on hover, single binds only)
        ActionButton {
            visible: line.editable && !line.isEditing && rowHover.hovered
            icon: "edit"
            onClicked: sheet.startEdit(line.row)
        }

        // ---- normal view: modifiers + keys
        Repeater {
            model: line.isEditing ? [] : line.row.mods
            KeyChip { required property string modelData; label: modelData }
        }
        Text {
            visible: !line.isEditing && line.row.mods.length > 0
            text: "+"
            font.family: Theme.font; font.pixelSize: 11
            color: Theme.textDim
        }
        Repeater {
            model: line.isEditing ? [] : line.row.keys
            KeyChip { required property string modelData; label: modelData; accent: true }
        }

        // ---- editor: toggle modifiers, press a key, save / cancel / reset
        Repeater {
            model: line.isEditing ? ["Super", "Ctrl", "Alt", "Shift"] : []
            KeyChip {
                required property string modelData
                label: modelData
                toggle: true
                checked: sheet.editMods[modelData.toLowerCase()]
                onClicked: { sheet.toggleMod(modelData.toLowerCase()); sheet.focusEditor() }
            }
        }
        Text {
            visible: line.isEditing
            text: "+"
            font.family: Theme.font; font.pixelSize: 11
            color: Theme.textDim
        }
        KeyChip {
            visible: line.isEditing
            label: sheet.editKey ? sheet.keyLabel(sheet.editKey) : "press a key"
            accent: true
            waiting: !sheet.editKey
        }
        ActionButton { visible: line.isEditing; icon: "check"; enabled: !!sheet.editKey && !sheet.conflict; onClicked: sheet.saveEdit() }
        ActionButton { visible: line.isEditing && line.custom; icon: "restart_alt"; onClicked: sheet.resetEdit() }
        ActionButton { visible: line.isEditing; icon: "close"; onClicked: sheet.cancelEdit() }
    }

    Text {
        visible: line.isEditing && sheet.conflict !== ""
        Layout.fillWidth: true
        text: "Already used by “" + sheet.conflict.replace(/^[^:]*:\s*/, "") + "”"
        font.family: Theme.font; font.pixelSize: 11
        color: Theme.error
        elide: Text.ElideRight
    }
}
