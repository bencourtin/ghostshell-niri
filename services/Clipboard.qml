pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Clipboard: historial del portapapeles (panels/ClipPanel.qml).
//
// Dos `wl-paste --watch` (texto e imagen) llaman a scripts/clipboard.py con cada
// copia. `setpriv --pdeathsig` los cierra si el shell muere sin avisar.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var entries: []       // [{id, kind, preview, mime, pinned, path}]
    property string copied: ""     // id de lo último copiado desde el panel
    property var queue: []         // órdenes pendientes para el script
    readonly property var script: ["/usr/bin/python3", "-I", Quickshell.shellPath("scripts/clipboard.py")]

    function refresh() { run(["list"]); }
    function copy(id: string) {
        copied = id;
        run(["copy", id]);
    }
    function pin(id: string) { run(["pin", id]); run(["list"]); }
    function remove(id: string) { run(["delete", id]); run(["list"]); }
    function wipe() { run(["wipe"]); run(["list"]); }

    function run(args: var) {
        queue = queue.concat([args]);
        next();
    }
    function next() {
        if (worker.running || queue.length === 0)
            return;
        worker.args = queue[0];
        queue = queue.slice(1);
        worker.command = script.concat(worker.args);
        worker.running = true;
    }

    Process {
        id: worker
        property var args: []
        stdout: StdioCollector {
            onStreamFinished: {
                if (worker.args[0] !== "list")
                    return;
                try {
                    root.entries = JSON.parse(text);
                } catch (e) {
                    root.entries = [];
                }
            }
        }
        onExited: Qt.callLater(root.next)
    }

    component Watcher: Process {
        id: watcher
        required property string type
        running: Prefs.value("cb.on") && (type !== "image" || Prefs.value("cb.img"))
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", type, "--watch"].concat(root.script, ["store"])
        // Si wl-paste se cae, se reintenta sin prisa.
        onExited: if (Prefs.value("cb.on"))
            retry.start()
        property Timer retry: Timer {
            interval: 10000
            onTriggered: watcher.running = Qt.binding(() => Prefs.value("cb.on") && (watcher.type !== "image" || Prefs.value("cb.img")))
        }
    }
    Watcher { type: "text" }
    Watcher { type: "image" }
}
