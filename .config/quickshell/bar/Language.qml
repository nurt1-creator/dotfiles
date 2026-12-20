// Раскладка клавиатуры (en / ru). Клик — переключить.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Module {
    id: root
    property string layout: "–"

    function short(name) {
        const n = name.toLowerCase()
        if (n.startsWith("english")) return "en"
        if (n.startsWith("russian")) return "ru"
        return n.slice(0, 2)
    }

    text: layout
    onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/Scripts/layout.sh"])

    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "activelayout") root.layout = root.short(e.data.split(",").pop())
        }
    }

    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const kb = JSON.parse(text).keyboards
                const main = kb.find(k => k.main) ?? kb[0]
                if (main) root.layout = root.short(main.active_keymap)
            }
        }
    }
}
