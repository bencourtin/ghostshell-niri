pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// SysStats: uso de CPU, RAM, disco y GPU, y tiempo encendido.
//
// Solo se mide mientras alguien lo necesita (`SysStats.watchers > 0`): el
// dashboard suma 1 al abrirse y resta 1 al cerrarse. Así no hay procesos
// corriendo cada 2 s cuando nadie mira.
//
//   cpu      0..100 (%), calculado entre dos lecturas de /proc/stat
//   ramUsed / ramTotal   en GB (MemTotal - MemAvailable de /proc/meminfo)
//   disk     0..100 (%) de / (df)
//   gpu      { name, util, memUsed, memTotal (MB), temp } de nvidia-smi
//   uptime   segundos desde el arranque (/proc/uptime)

Singleton {
    id: root

    property int watchers: 0
    property real cpu: 0
    property real ramUsed: 0
    property real ramTotal: 0
    property real disk: 0
    property var gpu: null
    property real uptime: 0
    property real netDown: 0          // bytes/s recibidos
    property real netUp: 0            // bytes/s enviados

    // Últimos 60 s en %, para la pestaña Rendimiento (48 muestras).
    property bool fast: false
    property var history: ({cpu: [], gpu: [], vram: [], ram: []})
    property double _sampled: 0
    function record() {
        const now = Date.now();
        const old = now - _sampled > 10000 ? ({cpu: [], gpu: [], vram: [], ram: []}) : history;
        _sampled = now;
        const add = (list, v) => [...list, Math.max(0, Math.min(100, Math.round(v)))].slice(-48);
        history = {
            cpu: add(old.cpu, cpu),
            gpu: add(old.gpu, gpu?.util ?? 0),
            vram: add(old.vram, gpu ? gpu.memUsed * 100 / gpu.memTotal : 0),
            ram: add(old.ram, ramTotal > 0 ? ramUsed * 100 / ramTotal : 0)
        };
    }
    property var _net: null

    FileView {
        id: net
        path: "/proc/net/dev"
        onLoaded: {
            let rx = 0, tx = 0;
            for (const line of text().split("\n").slice(2)) {
                const [name, rest] = line.split(":");
                if (rest && !/^\s*(lo|docker|veth|br-|virbr)/.test(name))
{
                    const f = rest.trim().split(/\s+/);
                    rx += Number(f[0]);
                    tx += Number(f[8]);
                }
            }
            const now = Date.now();
            if (root._net && now > root._net.at) {
                root.netDown = Math.max(0, (rx - root._net.rx) * 1000 / (now - root._net.at));
                root.netUp = Math.max(0, (tx - root._net.tx) * 1000 / (now - root._net.at));
            }
            root._net = {rx, tx, at: now};
        }
    }

    function upText(): string {
        const m = Math.floor(uptime / 60);
        const h = Math.floor(m / 60);
        return h > 0 ? `${h} h ${m % 60} min` : `${m} min`;
    }

    // Lectura suelta, para quien solo quiere el tiempo encendido.
    function refreshUptime() {
        up.reload();
    }

    // CPU: guardamos el total y el ocioso anteriores.
    property var _prev: null

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + f[4];      // idle + iowait
            const total = f.reduce((a, b) => a + b, 0);
            if (root._prev) {
                const dt = total - root._prev.total;
                if (dt > 0)
                    root.cpu = Math.round(100 * (1 - (idle - root._prev.idle) / dt));
            }
            root._prev = {
                idle,
                total
            };
        }
    }
    FileView {
        id: mem
        path: "/proc/meminfo"
        onLoaded: {
            const get = k => parseInt((text().match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1]);
            root.ramTotal = get("MemTotal") / 1048576;
            root.ramUsed = (get("MemTotal") - get("MemAvailable")) / 1048576;
        }
    }
    FileView {
        id: up
        path: "/proc/uptime"
        onLoaded: root.uptime = parseFloat(text())
    }

    Process {
        id: df
        command: ["df", "--output=pcent", "/"]
        stdout: StdioCollector {
            onStreamFinished: root.disk = parseInt(text.split("\n")[1]) || 0
        }
    }
    Process {
        id: smi
        command: ["nvidia-smi", "--query-gpu=name,utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(",").map(x => x.trim());
                if (p.length >= 5)
                    root.gpu = {
                        name: p[0].replace("NVIDIA GeForce ", ""),
                        util: parseInt(p[1]),
                        memUsed: parseInt(p[2]),
                        memTotal: parseInt(p[3]),
                        temp: Math.round(parseFloat(p[4])),
                        power: Math.round(parseFloat(p[5])) || 0
                    };
                root.record();
            }
        }
    }

    function poll() {
        stat.reload();
        mem.reload();
        up.reload();
        net.reload();
        if (!df.running)
            df.running = true;
        if (!smi.running)
            smi.running = true;
    }

    Timer {
        running: root.watchers > 0
        interval: root.fast ? 1250 : 2000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.poll()
    }

    // El tiempo encendido se usa también en el perfil del panel Avisos.
    Component.onCompleted: up.reload()
}
