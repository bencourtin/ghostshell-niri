pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ^ pragma e imports van ANTES de cualquier comentario. El escáner de
//   Quickshell lee el archivo solo hasta la primera llave de apertura, aunque
//   esté dentro de un comentario:
//     * si un pragma Singleton queda después, el archivo deja de ser singleton;
//     * si un import queda después, ese módulo qs.* no se registra
//       ("module qs.x is not installed").
//   Ninguno de los dos da un error que apunte a la causa.

// Config: ajustes del usuario, en ~/.config/niri-shell/config.json.
//
// Cómo funciona:
//   * FileView lee el archivo y JsonAdapter lo convierte en propiedades QML.
//     Cada propiedad declarada abajo es una clave del JSON, y su valor inicial
//     es el valor por defecto si la clave falta.
//   * Si el archivo no existe, se crea con esos valores por defecto.
//   * watchChanges: si lo editas a mano, se recarga solo.
//   * Si el shell cambia una propiedad (p. ej. Config.theme.mode = "dark"),
//     JsonAdapter emite adapterUpdated y lo escribimos de vuelta al disco.
//
// Nombres de clave: no pueden empezar con "on" (QML los toma por manejadores de
// señal) ni llamarse "error". Por eso los colores usan sufijo "Fg".

Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri-shell"
    readonly property string path: dir + "/config.json"

    // Accesos cortos: Config.theme.mode, Config.glass.opacity, ...
    readonly property alias theme: adapter.theme
    readonly property alias glass: adapter.glass
    readonly property alias weather: adapter.weather
    readonly property alias dashboard: adapter.dashboard
    readonly property alias general: adapter.general
    readonly property alias bar: adapter.bar
    readonly property alias screen: adapter.screen
    readonly property alias wallpaper: adapter.wallpaper
    readonly property alias advanced: adapter.advanced
    readonly property alias storage: adapter.storage
    property alias appCategories: adapter.appCategories
    property alias prefs: adapter.prefs
    property alias niriPrefs: adapter.niriPrefs
    readonly property alias ai: adapter.ai
    readonly property alias games: adapter.games
    readonly property alias launcher: adapter.launcher
    readonly property alias net: adapter.net
    readonly property alias electronics: adapter.electronics

    readonly property string barEdge: ["top", "bottom", "left", "right"].includes(bar.edge) ? bar.edge : "top"
    readonly property bool verticalBar: barEdge === "left" || barEdge === "right"
    readonly property var barOrder: {
        const defaults = ["windows", "apps", "center", "tray", "system"];
        // Una isla ausente está quitada. La central y la de sistema son fijas.
        const order = Array.from(bar.order).filter((id, i, all) => defaults.includes(id) && all.indexOf(id) === i);
        return order.includes("center") && order.includes("system") ? order : defaults;
    }

    // true cuando ya hay valores reales (leídos o recién creados).
    property bool ready: false

    function save() {
        file.writeAdapter();
    }

    FileView {
        id: file
        path: root.path
        // Lectura bloqueante al inicio: Theme necesita los valores en su
        // Component.onCompleted para lanzar matugen con la config correcta.
        blockLoading: true
        watchChanges: true
        // El "no existe" de la primera vez se maneja en onLoadFailed: sin ruido en el log.
        printErrors: false
        // Si la escritura se corta a medias, no queda un JSON roto.
        atomicWrites: true

        onFileChanged: reload()
        // Se escribe una sola vez al terminar el bloque que cambió los valores.
        // Si se escribiera en cada asignación, la recarga por watchChanges
        // pisaría los cambios a medias (así se corrompían las coordenadas).
        onAdapterUpdated: Qt.callLater(root.save)
        onLoaded: root.ready = true
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                // Primera ejecución: crear la carpeta y escribir los valores por defecto.
                mkdir.running = true;
            } else {
                console.warn("Config: no se pudo leer", root.path, "error", error);
                root.ready = true; // seguimos con los valores por defecto
            }
        }

        JsonAdapter {
            id: adapter
            property var appCategories: ({})
            // Ajustes: solo lo que difiere del defecto (services/Prefs.qml).
            property var prefs: ({})
            // Lo pedido para niri (services/NiriSettings.qml).
            property var niriPrefs: ({})

            // ---------- Tema (matugen) ----------
            property JsonObject theme: JsonObject {
                // "wallpaper": el color sale de la imagen; "color": de seedColor.
                property string source: "wallpaper"
                property string wallpaper: Quickshell.env("HOME") + "/.config/niri/current_wallpaper"
                property string seedColor: "#5ee6d0"
                // Claro por defecto (handoff); oscuro opcional.
                property string mode: "light"
                property string scheme: "tonal-spot"
                // -1 (mínimo) .. 0 (estándar) .. 1 (máximo).
                property real contrast: 0
                // "Aplicar tema a": plantillas opcionales de matugen.
                property bool applyObsidian: true
                property bool applySpotify: false   // requiere preparar Spicetify (docs/tema.md)
                property bool applyZed: false       // genera ~/.config/zed/themes/matugen.json
                property bool applyNautilus: false  // @import en gtk.css, con diff previo
            }

            // ---------- Vidrio de las islas ----------
            property JsonObject glass: JsonObject {
                // Opacidad en %, 30..100. En modo claro nunca baja de 70.
                property int opacity: 82
                // Desenfoque en px, 0..40 (lo aplica niri, ver hito 2).
                property int blur: 22
            }

            // ---------- Clima (hito 4) ----------
            // Dos ciudades: la de casa (por defecto) y una segunda para comparar.
            // Coordenadas para Open-Meteo; el nombre es solo para mostrar.
            property JsonObject weather: JsonObject {
                property string city: "Santiago"
                property real latitude: -33.45694
                property real longitude: -70.64827
                property string city2: "Shanghái"
                property real latitude2: 31.22222
                property real longitude2: 121.45806
                // Clima animado (Ajustes > Barra e islas).
                property bool animated: true
                property string effects: "full"     // full | reduced | static
                // Unidades ("" = según general.units, para configuraciones viejas).
                property string tempUnit: ""        // c | f
                property string windUnit: ""        // kmh | ms | mph
                property string pressureUnit: "hpa" // hpa | mmhg
                // Secciones visibles del panel y minutos entre consultas.
                property list<string> tabs: ["today", "week", "air", "sun"]
                property int refresh: 15            // 15 | 30 | 60
            }

            // ---------- General (hito 5) ----------
            property JsonObject general: JsonObject {
                property bool clock24: true
                property string units: "metric"      // metric | imperial
                property bool doNotDisturb: false
                property int notifSeconds: 5         // 0 = hasta cerrarla
            }

            // ---------- Barra e islas (hito 5) ----------
            property JsonObject bar: JsonObject {
                property string edge: "top"
                property list<string> order: ["windows", "apps", "center", "tray", "system"]
                property string center: "media"      // media (reproducción y hora) | clock (solo hora)
                property string dateLang: "zh"       // zh | es
                property bool showTray: true
            }

            // ---------- Pantalla y audio (hito 5) ----------
            property JsonObject screen: JsonObject {
                property int lockAfter: 0            // minutos de inactividad; 0 = nunca
                property int suspendAfter: 0         // minutos; 0 = nunca
                property bool nightAuto: false       // luz nocturna al atardecer (wlsunset con ubicación)
            }

            // ---------- Fondo (hito 5) ----------
            property JsonObject wallpaper: JsonObject {
                property string dir: Quickshell.env("HOME") + "/Pictures/wallpapers"
                // Script que aplica el fondo (el del rice: awww + matugen del rice).
                property string setCommand: Quickshell.env("HOME") + "/.config/niri/scripts/wallpaper.sh"
                property string auto: "no"           // no | hour | day
            }

            // ---------- Avanzado (hito 5) ----------
            property JsonObject advanced: JsonObject {
                property string animations: "full"   // full | reduced | none
            }

            // ---------- Almacenamiento (hito 5) ----------
            property JsonObject storage: JsonObject {
                // Dónde buscar modelos de IA (además de Ollama por su API).
                property string hfHub: Quickshell.env("HOME") + "/.cache/huggingface/hub"
            }

            // ---------- Juegos ----------
            property JsonObject games: JsonObject {
                property string pinned: "236390"    // appid que va primero (War Thunder)
            }

            // ---------- Lanzador ----------
            property JsonObject launcher: JsonObject {
                // Carpetas del modo f y de los proyectos del modo @ ("~" = tu carpeta).
                property list<string> folders: ["~"]
                property list<string> projects: ["~/Projects", "~/proyectos", "~/Proyectos", "~/src"]
                // Apps cuyo contenido copiado no se guarda en el historial.
                property list<string> clipSkip: ["keepassxc", "bitwarden", "1password", "enpass", "seahorse"]
                // Sesiones de trabajo: profile = id de Profiles; focus, dnd, game y
                // replay encienden lo suyo; apps = líneas "escritorio orden".
                property var sessions: [
                    {id: "dev", name: "Desarrollo", profile: "dev", focus: false, dnd: false, game: false, replay: false, apps: ["1 zed", "2 alacritty", "3 firefox"]},
                    {id: "zh", name: "Estudio de chino", profile: "", focus: true, dnd: true, game: false, replay: false, apps: []},
                    {id: "play", name: "Jugar", profile: "play", focus: false, dnd: false, game: true, replay: true, apps: ["steam"]}
                ]
            }

            // ---------- Red y puertos ----------
            property JsonObject net: JsonObject {
                property bool portAlert: false      // avisar de puertos nuevos expuestos a la LAN (sondea cada 5 s)
            }

            // ---------- Electrónica ----------
            // Apagada: no se vigilan puertos serie ni se muestran placas.
            property JsonObject electronics: JsonObject {
                property bool enabled: false
            }

            // ---------- Chat IA (hito 6) ----------
            property JsonObject ai: JsonObject {
                property string provider: "claude"   // claude | gpt
                // Modelo elegido por proveedor ("" = el que use la CLI por defecto).
                property string claudeModel: "sonnet"
                property string gptModel: ""
                // Esfuerzo (razonamiento) por proveedor ("" = el por defecto del modelo).
                property string claudeEffort: ""
                property string gptEffort: ""
                // Herramientas de las CLI: "off" (ninguna) | "readonly" (solo leer).
                property string tools: "off"
                property bool history: true          // guardar la conversación en este equipo
                property string icon: "bubble"       // botón de IA: bubble | orbit | han | core
            }

            // ---------- Dashboard (hito 4) ----------
            property JsonObject dashboard: JsonObject {
                // Repos que muestra la pestaña Dev (git status).
                property list<string> repos: [Quickshell.env("HOME") + "/Projects/niri-shell", Quickshell.env("HOME") + "/cachyos-hyprland-rice"]
                // Servicios de la pestaña Dev: "user:unidad" o "system:unidad".
                property list<string> services: ["user:wt-netwatch", "system:docker", "system:ollama"]
                property string editor: "code"
                property int serialBaud: 115200
                // GIF de la pestaña Media (ruta absoluta; vacío = no mostrar).
                property string gif: ""
            }
        }
    }

    // mkdir -p antes del primer writeAdapter (no confío en que cree la carpeta).
    Process {
        id: mkdir
        command: ["mkdir", "-p", root.dir]
        onExited: code => {
            if (code === 0) {
                file.writeAdapter();
                rearm.start();
            } else {
                console.warn("Config: no se pudo crear", root.dir);
            }
            root.ready = true;
        }
    }

    // Trampa encontrada: watchChanges no vigila un archivo que no existía
    // cuando FileView empezó a mirarlo. Tras crearlo, apagamos y encendemos
    // la vigilancia para que tome el archivo nuevo (comprobado en 0.3.2).
    Timer {
        id: rearm
        interval: 200
        onTriggered: {
            file.watchChanges = false;
            file.watchChanges = true;
        }
    }
}
