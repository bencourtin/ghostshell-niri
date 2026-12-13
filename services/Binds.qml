pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Binds: los atajos de la config de niri, para la chuleta (panels/KeysPanel.qml).
// Los lee scripts/niri-binds.py cada vez que se abre, así siempre están al día.
// Solo lectura: esta shell no edita la config de niri.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var binds: []
    property string path: ""
    property var warnings: []
    property bool loading: false

    function reload() {
        loading = true;
        reader.running = true;
    }

    Process {
        id: reader
        command: ["/usr/bin/python3", "-I", Quickshell.shellPath("scripts/niri-binds.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.binds = data.binds;
                    root.path = data.path.replace(Quickshell.env("HOME"), "~");
                    root.warnings = data.warnings;
                } catch (e) {
                    root.binds = [];
                    root.warnings = ["no se pudo ejecutar niri-binds.py"];
                }
                root.loading = false;
            }
        }
    }
}
