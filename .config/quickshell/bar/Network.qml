// Сеть. Клик — показать интерфейс и IP, ПКМ — настройки сети.
import QtQuick
import Quickshell
import Quickshell.Io

Module {
    id: root
    property string type: "none"   // wifi / ethernet / none
    property int signal: 0
    property string details: ""
    property bool showDetails: false

    icon: type === "ethernet" ? "lan"
        : type === "wifi" ? (signal > 75 ? "signal_wifi_4_bar" : signal > 50 ? "network_wifi_3_bar"
                           : signal > 25 ? "network_wifi_2_bar" : "network_wifi_1_bar")
        : "signal_wifi_off"
    iconColor: type === "none" ? Theme.outline : Theme.primary
    text: showDetails ? details : type === "wifi" ? signal + "%" : ""

    onClicked: showDetails = !showDetails
    onRightClicked: Quickshell.execDetached(["nm-connection-editor"])

    Process {
        id: proc
        // Печатает: "<тип> <сигнал> <интерфейс>: <ip/маска>"
        command: ["sh", "-c",
            "dev=$(ip route show default | awk '{print $5; exit}');" +
            "[ -z \"$dev\" ] && { echo none 0; exit; };" +
            "addr=$(ip -4 -o addr show \"$dev\" | awk '{print $4; exit}');" +
            "if [ -d /sys/class/net/$dev/wireless ]; then " +
            "  s=$(nmcli -t -f IN-USE,SIGNAL dev wifi 2>/dev/null | awk -F: '$1==\"*\"{print $2}');" +
            "  echo wifi ${s:-0} $dev: $addr; else echo ethernet 0 $dev: $addr; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ")
                root.type = p[0]; root.signal = parseInt(p[1]) || 0
                root.details = p.slice(2).join(" ")
            }
        }
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: proc.running = true }
}
