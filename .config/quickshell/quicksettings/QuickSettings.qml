// Quick settings (click the volume in the bar, or Super + P): a glass card under
// the bar with toggles (network, Bluetooth, Do Not Disturb, microphone, stay awake),
// monitor brightness, output / input volume sliders with device pickers, uptime and power buttons.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import "../bar"
import "../notifications"

PanelWindow {
    id: root
    property bool open: false
    property string expanded: ""      // "sink" / "source": which device list is open

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    readonly property var adapter: Bluetooth.defaultAdapter

    PwObjectTracker { objects: [root.sink, root.source] }

    function toggle() {
        open = !open
        if (open) { expanded = ""; net.running = true; up.running = true; Brightness.refresh(); card.forceActiveFocus() }
    }
    function run(cmd) { open = false; Quickshell.execDetached(cmd) }

    IpcHandler {
        target: "quicksettings"
        function toggle(): void { root.toggle() }
    }

    // ---------- Network: nmcli (wired or Wi-Fi) ----------
    property string netType: ""       // "ethernet" / "wifi" / ""
    property string netName: ""
    property bool hasWifi: false
    property bool wifiOn: false
    Process {
        id: net
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE,CONNECTION device; echo radio:$(nmcli radio wifi)"]
        stdout: StdioCollector {
            onStreamFinished: {
                let type = "", name = "", wifi = false, on = false
                for (const line of text.trim().split("\n")) {
                    if (line.startsWith("radio:")) { on = line.slice(6) === "enabled"; continue }
                    const [t, state, ...rest] = line.split(":")
                    if (t === "wifi") wifi = true
                    if ((t === "ethernet" || t === "wifi") && state === "connected" && !type) {
                        type = t; name = rest.join(":")
                    }
                }
                root.netType = type; root.netName = name; root.hasWifi = wifi; root.wifiOn = on
            }
        }
    }
    Process { id: wifiToggle; onExited: net.running = true }

    // ---------- Uptime ----------
    property string uptime: ""
    Process {
        id: up
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = Math.floor(parseFloat(text)), d = Math.floor(s / 86400)
                const h = Math.floor(s / 3600) % 24, m = Math.floor(s / 60) % 60
                root.uptime = "Up " + (d ? d + " d " : "") + (h ? h + " h " : "") + m + " min"
            }
        }
    }

    // ---------- Fullscreen overlay, card right under the bar ----------
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-quicksettings"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: open || card.opacity > 0
    mask: Region { item: root.open ? catcher : null }

    MouseArea { id: catcher; anchors.fill: parent; onClicked: root.open = false }

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.open ? Theme.marginTop + Theme.pillHeight + 8 : -height
        Behavior on y { NumberAnimation { duration: 320; easing.type: root.open ? Easing.OutBack : Easing.InCubic } }
        opacity: root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }

        width: 420
        height: content.implicitHeight + 28
        Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        radius: Theme.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder
        clip: true
        focus: root.open
        Keys.onEscapePressed: root.open = false

        MouseArea { anchors.fill: parent }   // clicks inside don't close it

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 12

            // ---------- Header: uptime + screenshot / lock / power ----------
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    Layout.leftMargin: 4
                    text: "schedule"
                    font.family: Theme.iconFont; font.pixelSize: 18
                    color: Theme.primary
                }
                Text {
                    Layout.fillWidth: true
                    text: root.uptime
                    font.family: Theme.font; font.pixelSize: 12; font.bold: true
                    color: Theme.textDim
                }
                IconBtn { icon: "screenshot_region"; onClicked: root.run([Quickshell.env("HOME") + "/.config/rofi/screenshot/screenshot.sh"]) }
                IconBtn { icon: "lock"; onClicked: root.run(["sh", "-c", "pidof hyprlock || hyprlock"]) }
                IconBtn { icon: "power_settings_new"; onClicked: root.run([Quickshell.env("HOME") + "/.config/rofi/powermenu/powermenu.sh"]) }
            }

            // ---------- Toggles ----------
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8; rowSpacing: 8

                Tile {
                    icon: root.netType === "wifi" ? "wifi" : root.netType === "ethernet" ? "lan"
                        : root.hasWifi && !root.wifiOn ? "wifi_off" : "signal_disconnected"
                    title: root.netType === "wifi" ? "Wi-Fi" : root.netType === "ethernet" ? "Ethernet" : "Network"
                    subtitle: root.netName || (root.hasWifi && !root.wifiOn ? "Wi-Fi off" : "Disconnected")
                    active: root.netType !== ""
                    // Wired only: nothing to toggle
                    clickable: root.hasWifi
                    onClicked: {
                        wifiToggle.command = ["nmcli", "radio", "wifi", root.wifiOn ? "off" : "on"]
                        wifiToggle.running = true
                    }
                }
                Tile {
                    visible: !!root.adapter
                    icon: root.adapter?.enabled ? "bluetooth" : "bluetooth_disabled"
                    title: "Bluetooth"
                    subtitle: {
                        if (!root.adapter?.enabled) return "Off"
                        const c = root.adapter.devices.values.filter(d => d.connected)
                        return c.length === 1 ? c[0].name : c.length ? c.length + " devices" : "On"
                    }
                    active: root.adapter?.enabled ?? false
                    onClicked: root.adapter.enabled = !root.adapter.enabled
                }
                Tile {
                    icon: Notifs.dnd ? "notifications_off" : "notifications"
                    title: "Do Not Disturb"
                    subtitle: Notifs.dnd ? "On" : "Off"
                    active: Notifs.dnd
                    onClicked: Notifs.dnd = !Notifs.dnd
                }
                Tile {
                    readonly property bool muted: root.source?.audio?.muted ?? true
                    icon: muted ? "mic_off" : "mic"
                    title: "Microphone"
                    subtitle: !root.source ? "No input" : muted ? "Muted" : "On"
                    active: !!root.source && !muted
                    clickable: !!root.source?.audio
                    onClicked: root.source.audio.muted = !root.source.audio.muted
                }
                Tile {
                    icon: "nightlight"
                    title: "Night light"
                    subtitle: NightLight.enabled ? NightLight.temperature + " K"
                        : NightLight.auto ? "Auto " + NightLight.scheduleText : "Off"
                    active: NightLight.enabled
                    onClicked: NightLight.toggle()
                }
                Tile {
                    icon: "coffee"
                    title: "Stay awake"
                    subtitle: StayAwake.enabled ? "No auto lock" : "Off"
                    active: StayAwake.enabled
                    onClicked: StayAwake.enabled = !StayAwake.enabled
                }
            }

            // Night light: warmth (while on) and the schedule
            NightRow { Layout.fillWidth: true }

            // ---------- Monitor brightness (DDC/CI) ----------
            BrightnessRow { Layout.fillWidth: true }

            // ---------- Volume ----------
            VolumeRow {
                Layout.fillWidth: true
                node: root.sink
                icons: ["volume_off", "volume_mute", "volume_down", "volume_up"]
                expanded: root.expanded === "sink"
                onExpand: root.expanded = root.expanded === "sink" ? "" : "sink"
            }
            DeviceList {
                Layout.fillWidth: true
                visible: root.expanded === "sink"
                nodes: root.sinks
                current: root.sink
                onPicked: n => Pipewire.preferredDefaultAudioSink = n
            }
            VolumeRow {
                Layout.fillWidth: true
                visible: !!root.source
                node: root.source
                icons: ["mic_off", "mic", "mic", "mic"]
                expanded: root.expanded === "source"
                onExpand: root.expanded = root.expanded === "source" ? "" : "source"
            }
            DeviceList {
                Layout.fillWidth: true
                visible: root.expanded === "source"
                nodes: root.sources
                current: root.source
                onPicked: n => Pipewire.preferredDefaultAudioSource = n
            }

            Item { implicitHeight: 2 }
        }
    }
}
