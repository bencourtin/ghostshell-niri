pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Updates: actualizaciones pendientes del sistema. Solo consulta; instalar se
// hace en una terminal, donde paru pide contraseña y confirmación.
//
//   checkupdates   repos oficiales (usa una copia propia de la base de datos,
//                  no toca la del sistema)
//   paru -Qua      AUR
//
// Se comprueba al arrancar, cada 3 horas y después de cada operación de pacman.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var repo: []          // [{name, from, to}]
    property var aur: []
    property bool checked: false   // hubo al menos una consulta completa
    property bool repoFailed: false
    property bool aurFailed: false
    readonly property bool checking: official.running || foreign.running
    property real checkedAt: 0

    readonly property var packages: repo.concat(aur).map(p => Object.assign({reboot: needsReboot(p.name)}, p))
        .sort((a, b) => (b.reboot - a.reboot) || a.name.localeCompare(b.name))
    readonly property int count: packages.length
    readonly property bool nvidia: packages.some(p => p.reboot && /nvidia/.test(p.name))
    readonly property bool kernel: packages.some(p => p.reboot && /^linux/.test(p.name))

    // "Después": la píldora se oculta hasta que aparezca algo nuevo.
    property var dismissed: []
    readonly property bool pending: packages.some(p => !dismissed.includes(p.name + " " + p.to))
    function later() {
        dismissed = packages.map(p => p.name + " " + p.to);
    }

    // Alto de la vista en la isla (lo fija UpdatesView).
    property real viewHeight: 200

    function needsReboot(name: string): bool {
        return /^linux(-cachyos)?(-lts|-zen|-hardened)?$/.test(name)
            || /^linux-.*nvidia/.test(name)
            || /^(lib32-)?(nvidia-utils|nvidia-open|nvidia-dkms|opencl-nvidia)/.test(name)
            || name === "systemd";
    }
    function parse(text: string): var {
        return text.split("\n").map(line => line.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)$/))
            .filter(m => m).map(m => ({name: m[1], from: m[2], to: m[3]}));
    }

    function refresh() {
        if (checking)
            return;
        official.running = true;
        foreign.running = true;
    }
    // Al abrir la vista: solo si el dato tiene más de 10 minutos.
    function refreshIfStale() {
        if (Date.now() - checkedAt > 600000)
            refresh();
    }

    function install() {
        // execDetached: la actualización no debe morir si el shell se recarga.
        Quickshell.execDetached(["alacritty", "--hold", "--title", "Actualizar sistema", "-e", "paru", "-Syu"]);
    }

    function done() {
        if (!checking) {
            checked = true;
            checkedAt = Date.now();
        }
    }

    Process {
        id: official
        command: ["timeout", "120", "checkupdates", "--nocolor"]
        stdout: StdioCollector { id: officialOut }
        // 0 = hay, 2 = no hay; otra cosa = no se pudo (sin red, etc.).
        onExited: code => {
            root.repoFailed = code !== 0 && code !== 2;
            if (!root.repoFailed)
                root.repo = root.parse(officialOut.text);
            Qt.callLater(root.done);
        }
    }
    Process {
        id: foreign
        command: ["timeout", "60", "paru", "-Qua", "--color", "never"]
        stdout: StdioCollector { id: foreignOut }
        stderr: StdioCollector { id: foreignErr }
        // Sin actualizaciones paru sale con 1 y sin mensajes de error.
        onExited: code => {
            root.aurFailed = code !== 0 && !(code === 1 && foreignErr.text.trim() === "");
            if (!root.aurFailed)
                root.aur = root.parse(foreignOut.text);
            Qt.callLater(root.done);
        }
    }

    Timer {
        running: true
        interval: 30000
        onTriggered: root.refresh()
    }
    Timer {
        running: true
        repeat: true
        interval: 3 * 3600 * 1000
        onTriggered: root.refresh()
    }

    // Tras instalar (desde cualquier terminal) la lista quedaría vieja: se mira
    // cuándo cambió el registro de pacman, y solo sin el candado puesto.
    property string logStamp: ""
    Process {
        id: stamp
        command: ["stat", "-c", "%Y", "/var/log/pacman.log", "/var/lib/pacman/db.lck"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length !== 1)
                    return; // pacman sigue trabajando
                if (root.logStamp && lines[0] !== root.logStamp)
                    root.refresh();
                root.logStamp = lines[0];
            }
        }
    }
    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 30000
        onTriggered: stamp.running = true
    }
}
