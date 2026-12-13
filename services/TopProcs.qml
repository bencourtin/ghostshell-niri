pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// TopProcs: los 4 procesos que más usan la métrica elegida en Rendimiento.
// Solo mide con esa pestaña abierta.
//
//   cpu   top (segunda pasada: uso del último segundo, no el promedio de vida)
//   ram   ps (memoria residente)
//   gpu   nvidia-smi pmon, columna sm   ·   vram: columna fb

Singleton {
    id: root

    readonly property bool watching: Panels.current === "dash" && IslandState.dashTab === "perf"
    readonly property string metric: IslandState.perfMetric
    property var rows: []      // [{name, value, text}]
    property int cores: 1

    onWatchingChanged: {
        SysStats.fast = watching;
        if (watching)
            poll();
    }
    onMetricChanged: {
        rows = [];
        if (watching)
            poll();
    }

    // Procesos auxiliares que pertenecen a una misma app.
    function appName(name: string): string {
        if (/^(Isolated|Web Content|RDD Proc|WebExtensions|Privileged|Socket Proc|Utility Proc)/.test(name))
            return "firefox";
        return name;
    }
    function publish(entries: var, format: var) {
        const sums = new Map();
        for (const [name, value] of entries)
            // En GPU se listan también los que están en 0 % (como el mockup).
            if (value > 0 || metric === "gpu")
                sums.set(appName(name), (sums.get(appName(name)) ?? 0) + value);
        rows = Array.from(sums, ([name, value]) => ({name, value, text: format(value)}))
            .sort((a, b) => b.value - a.value).slice(0, 4);
    }

    function poll() {
        const proc = metric === "cpu" ? top : (metric === "ram" ? ps : pmon);
        if (!proc.running)
            proc.running = true;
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
        command: ["top", "-b", "-n", "2", "-d", "1", "-w", "512"]
        environment: ({LC_ALL: "C"})
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.metric !== "cpu")
                    return;
                const lines = text.split("\n");
                const start = lines.map(l => /^\s*PID\s+USER/.test(l)).lastIndexOf(true);
                const entries = lines.slice(start + 1).map(l => l.trim().split(/\s+/)).filter(f => f.length >= 12)
                    .map(f => [f.slice(11).join(" "), Number(f[8]) / root.cores]);
                root.publish(entries, v => (v < 10 ? v.toFixed(1).replace(".", ",") : Math.round(v)) + "%");
            }
        }
    }
    Process {
        id: ps
        command: ["ps", "-eo", "rss=,comm="]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.metric !== "ram")
                    return;
                const entries = text.split("\n").map(l => l.match(/^\s*(\d+)\s+(.*)$/)).filter(Boolean)
                    .map(m => [m[2].trim(), Number(m[1]) / 1048576]);
                root.publish(entries, v => v.toFixed(1).replace(".", ",") + " GB");
            }
        }
    }
    Process {
        id: pmon
        command: ["nvidia-smi", "pmon", "-c", "1", "-s", "um"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.metric !== "gpu" && root.metric !== "vram")
                    return;
                const lines = text.split("\n");
                // La primera cabecera da la posición de cada columna.
                const head = (lines[0] || "").replace("#", "").trim().split(/\s+/);
                const column = head.indexOf(root.metric === "gpu" ? "sm" : "fb");
                const name = head.indexOf("command");
                if (column < 0 || name < 0)
                    return;
                const entries = lines.filter(l => l && !l.startsWith("#")).map(l => l.trim().split(/\s+/)).filter(f => f.length > name)
                    .map(f => [f.slice(name).join(" "), Number(f[column]) || 0]);
                root.publish(entries, root.metric === "gpu" ? (v => v + "%") : (v => (v / 1024).toFixed(1).replace(".", ",") + " GB"));
            }
        }
    }
    Timer {
        running: root.watching
        interval: 3000
        repeat: true
        onTriggered: root.poll()
    }
}
