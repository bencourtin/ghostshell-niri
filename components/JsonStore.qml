// JsonStore: un JSON en ~/.local/share/niri-shell/ (carpeta solo para ti, 700).
// Emite loaded(datos) una vez al arrancar (y si editas el archivo, con watch).
// Si el archivo está roto no se sobrescribe: ready queda en false.

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property string file
    property var fallback
    property bool watch: false
    property bool ready: false
    signal loaded(var data)
    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/niri-shell"
    readonly property string path: dir + "/" + file

    function save(data) {
        if (ready)
            view.setText(JSON.stringify(data, null, 1) + "\n");
    }

    Process {
        running: true
        command: ["sh", "-c", "mkdir -p -- \"$0\" && chmod 700 -- \"$0\"", root.dir]
        onExited: view.path = root.path
    }
    FileView {
        id: view
        printErrors: false
        watchChanges: root.watch
        onFileChanged: reload()
        onLoaded: {
            let data;
            try {
                data = JSON.parse(text());
            } catch (e) {
                console.warn("JsonStore:", root.path, "no es JSON válido; no se toca");
                root.ready = false;
                return;
            }
            root.ready = true;
            root.loaded(data);
        }
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound)
                return;
            root.ready = true;
            root.loaded(root.fallback);
            root.save(root.fallback);
        }
    }
}
