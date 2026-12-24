pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Theme: el único lugar del que los componentes sacan colores, fuentes,
// medidas y animaciones. Ningún componente debería escribir un "#rrggbb".
//
// De dónde vienen los colores:
//   Config.theme (modo, esquema, contraste, origen)
//     -> scripts/theme.sh (matugen con su plantilla)
//     -> ~/.local/state/niri-shell/colors.json
//     -> FileView + JsonAdapter (abajo)
//     -> propiedades semánticas (accent, text, glass, ...)
//
// Al cambiar algo en Config, Theme vuelve a correr matugen; cuando colors.json
// cambia en disco, FileView lo recarga y todo lo enlazado se recolorea solo.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // =====================================================================
    // Colores semánticos (los nombres del mockup entre paréntesis)
    // =====================================================================
    readonly property bool light: c.mode !== "dark"

    readonly property color accent: c.primary            // (--ac)
    readonly property color accentFg: c.primaryFg        // (--on) texto sobre el acento
    readonly property color text: c.surfaceFg            // (--tx)
    readonly property color muted: c.surfaceVariantFg    // (--mut)
    readonly property color overlay: c.surfaceFg         // (--ov) se usa al 10-15 % para hover/pulsado
    readonly property color surface: c.surface           // (--surf)
    readonly property color surface2: c.surfaceContainer // (--surf2)
    readonly property color surfaceHigh: c.surfaceHigh
    readonly property color warm: c.tertiary             // (--warm) segundo acento
    readonly property color warmFg: c.tertiaryFg         // (--onwarm)
    readonly property color danger: c.danger
    readonly property color dangerFg: c.dangerFg
    readonly property color outline: c.outline
    readonly property color outlineVariant: c.outlineVariant

    // Vidrio (.g del mockup): la superficie con la opacidad de la config.
    // En modo claro la opacidad nunca baja de 70 % (si no, el texto oscuro
    // pierde contraste contra wallpapers oscuros).
    readonly property real glassOpacity: (light ? Math.max(Config.glass.opacity, 70) : Config.glass.opacity) / 100
    readonly property color glass: Qt.rgba(surface.r, surface.g, surface.b, glassOpacity)
    readonly property int blur: Config.glass.blur
    // Borde fino y sombra del mockup (1px blanco al 13 %, sombra 0 10 30 negra al 35 %).
    readonly property color glassBorder: Qt.rgba(1, 1, 1, 0.13)
    readonly property color shadow: Qt.rgba(0, 0, 0, 0.35)
    readonly property int shadowBlur: 30
    readonly property int shadowOffset: 10

    // Mezcla dos colores (equivale a color-mix(in srgb, a p%, b) del mockup).
    function mix(a: color, b: color, p: real): color {
        return Qt.rgba(a.r * p + b.r * (1 - p), a.g * p + b.g * (1 - p), a.b * p + b.b * (1 - p), a.a * p + b.a * (1 - p));
    }
    // Un color con otra opacidad: Theme.alpha(Theme.overlay, 0.1).
    function alpha(col: color, a: real): color {
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    // =====================================================================
    // Tipografía
    // =====================================================================
    readonly property QtObject font: QtObject {
        readonly property string sans: "Space Grotesk"
        readonly property string mono: "JetBrainsMono Nerd Font" // valores técnicos e íconos Nerd Font
        readonly property string cjk: "Noto Sans CJK SC"        // chino simplificado (fecha zh_CN)
        readonly property int small: 11
        readonly property int body: 13
        readonly property int title: 14
        readonly property int large: 20
    }

    // =====================================================================
    // Medidas (px, escala 1)
    // =====================================================================
    readonly property QtObject size: QtObject {
        readonly property int bar: 44          // alto de la barra / islas
        readonly property int margin: 16       // separación de la barra con el borde
        readonly property int gap: 10          // entre islas
        readonly property int hit: 44          // área clicable mínima (handoff)
        readonly property int button: 34       // botón redondo dentro de una isla
        readonly property int islandRadius: 22 // = bar / 2: islas en forma de píldora
        readonly property int panelRadius: 22
        readonly property int cardRadius: 18
        readonly property int icon: 18
    }

    // =====================================================================
    // Animación
    // =====================================================================
    // Duraciones en ms, multiplicadas por `scale` (0 = sin animaciones).
    // Desenfoque detrás de islas y paneles (apagado en modo juego).
    readonly property bool blurOn: Config.glass.blur > 0 && !(GameMode.active && Prefs.value("pw.blur"))

    readonly property QtObject anim: QtObject {
        // Ajustes > Avanzado > Animaciones: sí / reducidas / no.
        readonly property real scale: (GameMode.active && Prefs.value("pw.anim")) || Config.advanced.animations === "none" ? 0 : (Config.advanced.animations === "reduced" ? 0.5 : 1)
        readonly property int fast: 150 * scale
        readonly property int normal: 250 * scale
        readonly property int slow: 400 * scale
        readonly property int enter: 320 * scale // .in del mockup: .32s
        readonly property int spring: 550 * scale // menús y panel lateral con rebote
        // Curvas Material 3 para Easing.BezierSpline (los dos últimos 1,1 son obligatorios).
        readonly property var standard: [0.2, 0, 0, 1, 1, 1]
        readonly property var emphasizedIn: [0.05, 0.7, 0.1, 1, 1, 1]
        readonly property var emphasizedOut: [0.3, 0, 0.8, 0.15, 1, 1]
    }

    // =====================================================================
    // Esquemas que acepta matugen (los mismos chips que la pantalla Tema)
    // =====================================================================
    readonly property var schemes: ["tonal-spot", "content", "expressive", "fidelity", "fruit-salad", "monochrome", "neutral", "rainbow", "vibrant"]

    // =====================================================================
    // colors.json generado por matugen
    // =====================================================================
    readonly property string colorsPath: Quickshell.env("HOME") + "/.local/state/niri-shell/colors.json"
    readonly property alias colors: c   // acceso a todos los roles: Theme.colors.secondaryContainer

    FileView {
        id: colorsFile
        path: root.colorsPath
        watchChanges: true
        onFileChanged: reload()
        // Antes de la primera generación el archivo no existe: se usan los
        // valores por defecto de abajo, sin ensuciar el log.
        printErrors: false

        JsonAdapter {
            id: c
            // Por defecto: la paleta clara del mockup, por si matugen falla.
            property string mode: "light"
            property string scheme: ""
            property string contrast: ""
            property string source: ""
            property string primary: "#6f5d00"
            property string primaryFg: "#ffffff"
            property string primaryContainer: "#f9e287"
            property string primaryContainerFg: "#221b00"
            property string secondary: "#665e40"
            property string secondaryFg: "#ffffff"
            property string secondaryContainer: "#eee2bc"
            property string secondaryContainerFg: "#211b04"
            property string tertiary: "#8a4b00"
            property string tertiaryFg: "#ffffff"
            property string tertiaryContainer: "#ffdcc2"
            property string tertiaryContainerFg: "#2e1500"
            property string danger: "#ba1a1a"
            property string dangerFg: "#ffffff"
            property string surface: "#fdf8ec"
            property string surfaceFg: "#1f1b13"
            property string surfaceVariantFg: "#5b5446"
            property string surfaceLowest: "#ffffff"
            property string surfaceLow: "#faf3e0"
            property string surfaceContainer: "#f6efdc"
            property string surfaceHigh: "#f0e9d6"
            property string surfaceHighest: "#eae2d0"
            property string outline: "#7d7767"
            property string outlineVariant: "#cec6b4"
            property string shadow: "#000000"
            property string scrim: "#000000"
            property string inverseSurface: "#343027"
            property string inverseSurfaceFg: "#f7f0e2"
            property string inversePrimary: "#dcc66e"
        }
    }

    // =====================================================================
    // Generación (matugen vía scripts/theme.sh)
    // =====================================================================
    property bool generating: false
    property string lastError: ""

    // Todo lo que afecta a los colores, en una sola cadena: si cambia
    // cualquiera de esos valores (desde IPC, ajustes o editando config.json),
    // se regenera. El Timer agrupa cambios seguidos (p. ej. arrastrar un slider).
    readonly property string genKey: [Config.theme.source, Config.theme.wallpaper, Config.theme.seedColor, Config.theme.mode, Config.theme.scheme, Config.theme.contrast, Config.theme.applyObsidian, Config.theme.applySpotify, Config.theme.applyNautilus, Config.theme.applyZed].join("|")
    onGenKeyChanged: regenTimer.restart()

    function regenerate() {
        regenTimer.stop();
        if (gen.running) {
            // Ya hay una generación en curso: repetir al terminar con los valores nuevos.
            gen.again = true;
            return;
        }
        const t = Config.theme;
        // Arreglo de argumentos: cada valor llega tal cual al script,
        // sin pasar por un shell que pudiera interpretarlo.
        gen.command = [Quickshell.shellDir + "/scripts/theme.sh", "--mode", t.mode, "--scheme", t.scheme, "--contrast", Number(t.contrast).toFixed(2), "--source", t.source, "--wallpaper", t.wallpaper, "--color", t.seedColor, "--apps", [t.applyObsidian ? "obsidian" : "", t.applySpotify ? "spotify" : "", t.applyNautilus ? "nautilus" : "", t.applyZed ? "zed" : ""].filter(a => a).join(",")];
        root.generating = true;
        gen.running = true;
    }

    Timer {
        id: regenTimer
        interval: 300
        onTriggered: root.regenerate()
    }

    Process {
        id: gen
        property bool again: false
        stderr: StdioCollector {
            id: genErr
        }
        onExited: code => {
            root.generating = false;
            root.lastError = code === 0 ? "" : genErr.text.trim();
            if (code === 0) {
                // Al primer arranque FileView intenta vigilar una ruta aún inexistente.
                colorsFile.watchChanges = false;
                colorsFile.reload();
                colorsFile.watchChanges = true;
            } else {
                console.warn("Theme: matugen falló (" + code + "):", root.lastError);
            }
            if (again) {
                again = false;
                root.regenerate();
            }
        }
    }

    // Al arrancar se regenera siempre: el wallpaper pudo cambiar con el shell apagado.
    Component.onCompleted: regenerate()

    // =====================================================================
    // IPC: qs ipc -p <carpeta> call theme <función> [arg]
    // =====================================================================
    IpcHandler {
        target: "theme"

        function setMode(mode: string): string {
            if (mode !== "light" && mode !== "dark")
                return "modo inválido: usa light o dark";
            Config.theme.mode = mode;
            return "ok";
        }
        function toggleMode(): string {
            Config.theme.mode = root.light ? "dark" : "light";
            return Config.theme.mode;
        }
        function setScheme(scheme: string): string {
            if (root.schemes.indexOf(scheme) < 0)
                return "esquema inválido: " + root.schemes.join(", ");
            Config.theme.scheme = scheme;
            return "ok";
        }
        function setContrast(value: real): string {
            if (!(value >= -1 && value <= 1))
                return "contraste inválido: -1..1";
            Config.theme.contrast = value;
            return "ok";
        }
        function setSource(source: string): string {
            if (source !== "wallpaper" && source !== "color")
                return "origen inválido: wallpaper o color";
            Config.theme.source = source;
            return "ok";
        }
        function setColor(hex: string): string {
            if (!/^#[0-9a-fA-F]{6}$/.test(hex))
                return "color inválido: #rrggbb";
            Config.theme.seedColor = hex;
            Config.theme.source = "color";
            return "ok";
        }
        function setOpacity(percent: int): string {
            if (percent < 30 || percent > 100)
                return "opacidad inválida: 30..100";
            Config.glass.opacity = percent;
            return "ok";
        }
        function setBlur(px: int): string {
            if (px < 0 || px > 40)
                return "desenfoque inválido: 0..40";
            Config.glass.blur = px;
            return "ok";
        }
        // Útil tras cambiar el wallpaper (el hito 1 no lo vigila solo).
        function regenerate(): string {
            root.regenerate();
            return "ok";
        }
        function status(): string {
            return JSON.stringify({
                mode: c.mode,
                scheme: c.scheme,
                contrast: c.contrast,
                source: c.source,
                accent: c.primary,
                surface: c.surface,
                glassOpacity: root.glassOpacity,
                blur: root.blur,
                generating: root.generating,
                lastError: root.lastError
            });
        }
    }
}
