pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Sensors: temperatura de la CPU, leída de /sys/class/hwmon.
//
// El número de hwmonN cambia entre arranques, así que primero buscamos el
// sensor por nombre (k10temp en AMD, coretemp en Intel) y después leemos su
// temp1_input (miligrados) cada 3 s con un FileView.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Grados °C, o -1 si no se encontró sensor.
    property int cpuTemp: -1
    property string hwmonDir: ""

    // Busca el primer hwmon cuyo "name" sea k10temp o coretemp.
    // El script es fijo (no recibe datos de fuera), así que `sh -c` es seguro aquí.
    Process {
        running: true
        command: ["sh", "-c", "for d in /sys/class/hwmon/hwmon*; do n=$(cat \"$d/name\" 2>/dev/null); case \"$n\" in k10temp|coretemp) echo \"$d\"; exit 0;; esac; done"]
        stdout: StdioCollector {
            onStreamFinished: root.hwmonDir = text.trim()
        }
    }

    FileView {
        id: temp
        path: root.hwmonDir !== "" ? root.hwmonDir + "/temp1_input" : ""
        // /sys no avisa cambios por inotify: hay que releer a mano.
        onLoaded: root.cpuTemp = Math.round(parseInt(text()) / 1000)
    }

    Timer {
        running: root.hwmonDir !== ""
        interval: 3000
        repeat: true
        onTriggered: temp.reload()
    }
}
