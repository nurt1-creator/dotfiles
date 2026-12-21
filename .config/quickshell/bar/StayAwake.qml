// "Stay awake": while enabled, the bar holds a Wayland idle inhibitor, so
// hypridle neither locks nor turns the screen off. Not saved on purpose:
// after a restart it is always off.
pragma Singleton
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool enabled: false

    IpcHandler {
        target: "stayawake"
        function toggle(): void { root.enabled = !root.enabled }
        function status(): bool { return root.enabled }
    }
}
