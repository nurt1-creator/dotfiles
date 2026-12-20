// Точка входа Quickshell. Запуск: qs   (перезапуск: killall qs; qs -d)
import QtQuick
import Quickshell
import "bar"

ShellRoot {
    // Бар на каждом мониторе
    Variants {
        model: Quickshell.screens
        Bar { required property var modelData; screen: modelData }
    }
}
