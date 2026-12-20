// Цвета и размеры всего бара. Цвета читаются из colors.json,
// который matugen перезаписывает при смене обоев, — бар перекрашивается сам.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var c: ({})

    readonly property color primary:     c.primary ?? "#80d5d3"
    readonly property color onPrimary:   c.onPrimary ?? "#003736"
    readonly property color surface:     c.surface ?? "#0e1514"
    readonly property color surfaceHigh: c.surfaceContainerHigh ?? "#242b2a"
    readonly property color text:        c.onSurface ?? "#dde4e2"
    readonly property color textDim:     c.onSurfaceVariant ?? "#bec9c7"
    readonly property color outline:     c.outline ?? "#889392"
    readonly property color error:       c.error ?? "#ffb4ab"

    // Размеры (повторяют старый Waybar)
    readonly property int barHeight: 36
    readonly property int marginTop: 6
    readonly property int marginSide: 100
    readonly property int radius: 8
    readonly property int islandHeight: 26
    readonly property int pad: 10

    readonly property string font: "JetBrains Mono"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property int fontSize: 13
    readonly property int iconSize: 17
    readonly property int anim: 250   // длительность анимаций, мс

    FileView {
        path: Quickshell.shellDir + "/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.c = JSON.parse(text()) } catch (e) { console.warn("colors.json:", e) }
        }
    }
}
