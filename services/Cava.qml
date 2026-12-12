pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Cava: niveles del audio que suena, para el visualizador circular.
//
// cava escucha PipeWire y, con la config de cava/config, imprime 30 veces por
// segundo una línea "12;40;7;...;" con 48 valores de 0 a 100.
// Solo corre mientras `active` (la pestaña Media visible y algo sonando).
//
//   Cava.levels   [48 números 0..100]

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool active: false
    property var levels: Array(48).fill(0)

    Process {
        running: root.active
        command: ["cava", "-p", Quickshell.shellDir + "/cava/config"]
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";").filter(x => x !== "").map(Number);
                if (v.length === 48)
                    root.levels = v;
            }
        }
        onRunningChanged: if (!running)
            root.levels = Array(48).fill(0)
    }
}
