pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Session: datos del usuario para el perfil (panel Avisos y dashboard).
//
//   user, host        de $USER y /etc/hostname
//   avatar            ~/.face si existe (convención de los gestores de sesión)
//   banner            el wallpaper actual (Config.theme.wallpaper)
//   wmVersion         "niri 26.04" (niri --version)

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string user: Quickshell.env("USER") || "usuario"
    property string host: ""
    property string avatar: ""
    // Ruta real (no el enlace): así la imagen se recarga cuando cambia el fondo.
    readonly property string banner: Wallpapers.current || Config.theme.wallpaper
    property string wmVersion: "niri"

    FileView {
        path: "/etc/hostname"
        onLoaded: root.host = text().trim()
    }
    FileView {
        path: Quickshell.env("HOME") + "/.face"
        printErrors: false
        onLoaded: root.avatar = "file://" + path
    }
    Process {
        running: true
        command: ["niri", "--version"]
        stdout: StdioCollector {
            // "niri 26.04 (8ed0da4)" -> "niri 26.04"
            onStreamFinished: root.wmVersion = text.trim().split(" ").slice(0, 2).join(" ")
        }
    }
}
