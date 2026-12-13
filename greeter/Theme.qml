pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colores y fuentes del greeter. Es una copia reducida del Theme del shell:
// el usuario `greeter` no puede leer tu home, así que lee el colors.json de la
// carpeta compartida (en vista previa, el tuyo).
Singleton {
    id: root

    readonly property color accent: c.primary
    readonly property color accentFg: c.primaryFg
    readonly property color text: c.surfaceFg
    readonly property color muted: c.surfaceVariantFg
    readonly property color warm: c.tertiary
    readonly property color warmFg: c.tertiaryFg
    readonly property color danger: c.danger
    readonly property color ok: c.mode === "dark" ? "#8fd27a" : "#2f6b22"

    readonly property color glass: alpha(c.surface, 0.84)
    readonly property color glassBorder: Qt.rgba(1, 1, 1, 0.3)
    readonly property color soft: alpha(c.surfaceFg, 0.08)
    readonly property color line: alpha(c.surfaceFg, 0.16)
    readonly property color field: alpha(c.surfaceLowest, 0.6)

    readonly property string sans: "Space Grotesk"
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property string cjk: "Noto Sans CJK SC"

    function alpha(col: color, a: real): color {
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    FileView {
        path: Greeter.colorsPath
        watchChanges: true
        onFileChanged: reload()
        printErrors: false

        // Valores por defecto: la paleta del mockup.
        JsonAdapter {
            id: c
            property string mode: "light"
            property string primary: "#6f5d00"
            property string primaryFg: "#ffffff"
            property string tertiary: "#8a4b00"
            property string tertiaryFg: "#ffffff"
            property string danger: "#ba1a1a"
            property string surface: "#fdf8ec"
            property string surfaceFg: "#1f1b13"
            property string surfaceVariantFg: "#5b5446"
            property string surfaceLowest: "#ffffff"
        }
    }
}
