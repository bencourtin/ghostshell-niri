pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Wallpapers: los fondos de Config.wallpaper.dir y cómo aplicar uno.
//
// Aplicar = ejecutar el script del rice (Config.wallpaper.setCommand, por
// defecto ~/.config/hypr/scripts/wallpaper.sh <imagen>): pone el fondo con
// awww, actualiza el enlace current_wallpaper y corre el matugen del rice.
// Al terminar, regeneramos también el tema de este shell (que lee ese enlace).
//
// Cambio automático (Config.wallpaper.auto): cada hora o cada día, uno al azar.

Singleton {
    id: root

    readonly property alias model: folder
    // Ruta real del fondo actual (el enlace current_wallpaper resuelto).
    property string current: ""
    property bool applying: false

    function refreshCurrent() {
        resolve.running = true;
    }
    Process {
        id: resolve
        command: ["readlink", "-f", Config.theme.wallpaper]
        stdout: StdioCollector {
            onStreamFinished: root.current = text.trim()
        }
    }
    Component.onCompleted: refreshCurrent()

    FolderListModel {
        id: folder
        folder: "file://" + Config.wallpaper.dir
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    property string _next: ""   // pedido mientras se aplicaba otro
    function apply(path: string) {
        if (applying) {
            _next = path;
            return;
        }
        applying = true;
        setter.command = [Config.wallpaper.setCommand, path];
        setter.running = true;
    }
    function applyRandom() {
        if (folder.count > 0)
            apply(folder.get(Math.floor(Math.random() * folder.count), "filePath"));
    }

    Process {
        id: setter
        onExited: {
            root.applying = false;
            root.refreshCurrent();
            Theme.regenerate();
            if (root._next !== "") {
                const path = root._next;
                root._next = "";
                root.apply(path);
            }
        }
    }

    Timer {
        running: Config.wallpaper.auto !== "no"
        interval: Config.wallpaper.auto === "day" ? 86400000 : 3600000
        repeat: true
        onTriggered: root.applyRandom()
    }
}
