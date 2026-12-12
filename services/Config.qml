pragma Singleton
// ^ Debe ir antes de cualquier "{", incluso en comentarios: Quickshell busca el
//   pragma leyendo hasta la primera llave, y si la encuentra antes, el archivo
//   deja de ser singleton sin dar error.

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

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri-shell"
    readonly property string path: dir + "/config.json"

    // Accesos cortos: Config.theme.mode, Config.glass.opacity, ...
    readonly property alias theme: adapter.theme
    readonly property alias glass: adapter.glass
    readonly property alias weather: adapter.weather

    // true cuando ya hay valores reales (leídos o recién creados).
    property bool ready: false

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
        onAdapterUpdated: writeAdapter()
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

            // ---------- Tema (matugen) ----------
            property JsonObject theme: JsonObject {
                // "wallpaper": el color sale de la imagen; "color": de seedColor.
                property string source: "wallpaper"
                property string wallpaper: Quickshell.env("HOME") + "/.config/hypr/current_wallpaper"
                property string seedColor: "#5ee6d0"
                // Claro por defecto (handoff); oscuro opcional.
                property string mode: "light"
                property string scheme: "tonal-spot"
                // -1 (mínimo) .. 0 (estándar) .. 1 (máximo).
                property real contrast: 0
            }

            // ---------- Vidrio de las islas ----------
            property JsonObject glass: JsonObject {
                // Opacidad en %, 30..100. En modo claro nunca baja de 70.
                property int opacity: 82
                // Desenfoque en px, 0..40 (lo aplica niri, ver hito 2).
                property int blur: 22
            }

            // ---------- Clima (hito 4) ----------
            property JsonObject weather: JsonObject {
                // Pregunta abierta del handoff: ciudad por defecto.
                property string city: ""
                property real latitude: 0
                property real longitude: 0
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
