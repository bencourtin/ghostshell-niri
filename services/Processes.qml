pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Processes: tus procesos, para Ajustes > Entornos y procesos.
//
// Solo mide con esa sección abierta. Terminar envía TERM a un proceso propio,
// tras confirmar, y nunca a los que sostienen la sesión (niri, Quickshell...).
// Mientras se espera la confirmación la lista no se reordena.

Singleton {
    id: root

    property bool watching: false
    property string sortBy: "cpu"      // cpu | ram
    property var all: []               // [{pid, name, cpu, ram (MB)}]
    property int asking: 0             // PID que espera confirmación
    property int cores: 1

    readonly property var rows: all.slice().sort((a, b) => sortBy === "cpu" ? b.cpu - a.cpu || b.ram - a.ram : b.ram - a.ram).slice(0, 8)

    readonly property var essential: /^(niri|qs|quickshell|systemd|\(sd-pam\)|pipewire|pipewire-pulse|wireplumber|Xwayland|xwayland-satell|dbus-daemon|dbus-broker|dbus-broker-lau|polkit-kde-auth|xdg-desktop-por|xdg-document-po|xdg-permission-|awww-daemon)$/
    function isProtected(p): bool {
        return essential.test(p.name) || p.pid === Quickshell.processId;
    }

    onWatchingChanged: {
        asking = 0;
        if (watching)
            poll();
    }
    function poll() {
        if (!top.running && asking === 0)
            top.running = true;
    }
    // Primer clic: pedir confirmación; segundo: terminar.
    function terminate(p) {
        if (isProtected(p))
            return;
        if (asking !== p.pid) {
            asking = p.pid;
            forget.restart();
            return;
        }
        asking = 0;
        // Solo si sigue en la lista con el mismo nombre (el PID no cambió de dueño).
        if (all.some(x => x.pid === p.pid && x.name === p.name))
            Quickshell.execDetached(["kill", "-TERM", String(p.pid)]);
        refresh.restart();
    }

    Timer {
        id: forget
        interval: 4000
        onTriggered: root.asking = 0
    }
    Timer {
        id: refresh
        interval: 800
        onTriggered: root.poll()
    }
    Timer {
        running: root.watching
        interval: 3000
        repeat: true
        onTriggered: root.poll()
    }
    Process {
        running: true
        command: ["nproc"]
        stdout: StdioCollector {
            onStreamFinished: root.cores = parseInt(text) || 1
        }
    }
    Process {
        id: top
        command: ["top", "-b", "-n", "2", "-d", "1", "-w", "512", "-u", Quickshell.env("USER")]
        environment: ({LC_ALL: "C"})
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.asking !== 0)
                    return;
                const lines = text.split("\n");
                const start = lines.map(l => /^\s*PID\s+USER/.test(l)).lastIndexOf(true);
                // RES viene en KiB, o con sufijo m / g.
                const mb = s => s.endsWith("g") ? parseFloat(s) * 1024 : s.endsWith("m") ? parseFloat(s) : parseFloat(s) / 1024;
                root.all = lines.slice(start + 1).map(l => l.trim().split(/\s+/)).filter(f => f.length >= 12 && f[11] !== "top")
                    .map(f => ({pid: Number(f[0]), name: f.slice(11).join(" "), cpu: Number(f[8]) / root.cores, ram: mb(f[5])}));
            }
        }
    }
}
