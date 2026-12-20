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
    readonly property color outlineVariant: c.outlineVariant ?? "#3f4948"
    readonly property color error:       c.error ?? "#ffb4ab"

    // Размеры
    readonly property int pillHeight: 40     // высота островка
    readonly property int marginTop: 6       // отступ от верха экрана
    readonly property int gap: 6             // зазор между окнами и баром
    readonly property int radius: 14         // скругление панелей
    readonly property int pad: 8

    readonly property string font: "JetBrains Mono"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property int fontSize: 13
    readonly property int clockSize: 17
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
