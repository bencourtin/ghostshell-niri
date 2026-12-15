pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// DevInfo: datos de la pestaña Dev del dashboard.
//
//   repos     [{name, path, ok, branch, changes, ahead, added, removed}]
//             de Config.dashboard.repos
//   services  [{id, unit, user, installed, active}] de Config.dashboard.services
//   serial    ["/dev/ttyUSB0", ...] + serialInfo {dev: "modelo"}
//
// git y systemctl se consultan cada 5 s solo con la pestaña Dev abierta
// (`watching`). Los puertos serie se escuchan (udev) solo con
// Config.electronics.enabled, para anunciarlos en la isla central.

Singleton {
    id: root

    property bool watching: false
    property var repos: []
    property var services: []     // [{id, unit, user, installed, active}]
    property var serial: []
    property var serialInfo: ({})

    signal serialAdded(string dev)

    // Aviso de placa (island/BoardView.qml): cuál se muestra y si el monitor está abierto.
    property string board: ""
    property bool monitor: false
    function showBoard(dev: string) {
        board = dev;
        monitor = false;
        Panels.open("board", "");
    }

    // ---------- git ----------
    // --no-optional-locks: mirar no debe bloquear tus propios comandos git.
    property var _repoMap: ({})
    function store(path: string, changes: var) {
        const next = Object.assign({}, _repoMap);
        next[path] = Object.assign({name: path.split("/").pop(), path, ok: false, branch: "?", changes: 0, ahead: 0, added: 0, removed: 0}, next[path], changes);
        _repoMap = next;
        repos = Array.from(Config.dashboard.repos).map(r => _repoMap[r]).filter(Boolean);
    }
    Instantiator {
        id: gitInst
        model: Config.dashboard.repos
        delegate: QtObject {
            id: repo
            required property string modelData
            function poll() {
                if (!status.running)
                    status.running = true;
                if (!diff.running)
                    diff.running = true;
            }
            property Process status: Process {
                command: ["git", "--no-optional-locks", "-C", repo.modelData, "status", "--porcelain=v1", "--branch"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const lines = text.split("\n").filter(l => l !== "");
                        const head = lines[0] ?? "";
                        // "## rama...origin/rama [ahead 2]" o "## No commits yet on rama"
                        root.store(repo.modelData, {
                            ok: head.startsWith("##"),
                            branch: (head.match(/^## (?:No commits yet on )?([^\s]+?)(?:\.\.\.|\s|$)/) || [0, "?"])[1],
                            ahead: Number((head.match(/ahead (\d+)/) || [0, 0])[1]),
                            changes: Math.max(0, lines.length - 1)
                        });
                    }
                }
            }
            property Process diff: Process {
                command: ["git", "--no-optional-locks", "-C", repo.modelData, "diff", "--shortstat", "HEAD"]
                stdout: StdioCollector {
                    onStreamFinished: root.store(repo.modelData, {
                        added: Number((text.match(/(\d+) insertion/) || [0, 0])[1]),
                        removed: Number((text.match(/(\d+) deletion/) || [0, 0])[1])
                    })
                }
            }
        }
    }

    // ---------- servicios ----------
    property var _states: ({})
    function publishServices() {
        services = serviceList().map(s => Object.assign(s, _states[s.id] ?? {installed: false, active: false, memory: 0}));
    }
    // Entradas válidas de la config (nombres de unidad sin caracteres raros).
    function serviceList(): var {
        return Array.from(Config.dashboard.services).map(id => id.match(/^(user|system):([\w@.-]+)$/)).filter(Boolean)
            .map(m => ({id: m[0], user: m[1] === "user", unit: m[2]}));
    }
    function systemctl(service: var, args: var): var {
        return ["systemctl", ...(service.user ? ["--user"] : []), ...args, service.unit];
    }
    function toggleService(service: var) {
        // Las unidades del sistema piden la contraseña por el agente de polkit.
        const command = systemctl(service, [service.active ? "stop" : "start"]);
        // Al detener Docker, también su socket: si no, se reactiva solo.
        if (service.active && !service.user && service.unit === "docker")
            command.splice(command.length - 1, 0, "docker.socket");
        Quickshell.execDetached(command);
        refresh.restart();
    }
    Instantiator {
        id: serviceInst
        model: root.serviceList()
        delegate: Process {
            required property var modelData
            command: root.systemctl(modelData, ["show", "--property=LoadState,ActiveState,MemoryCurrent"])
            stdout: StdioCollector {
                onStreamFinished: {
                    const next = Object.assign({}, root._states);
                    // MemoryCurrent en bytes; "[not set]" si no hay contabilidad.
                    next[modelData.id] = {installed: /LoadState=loaded/.test(text), active: /ActiveState=active/.test(text),
                        memory: Number((text.match(/MemoryCurrent=(\d+)/) || [0, 0])[1])};
                    root._states = next;
                    root.publishServices();
                }
            }
        }
    }

    function poll() {
        if (wantContainers && !docker.running)
            docker.running = true;
        for (let i = 0; i < gitInst.count; i++)
            gitInst.objectAt(i)?.poll();
        for (let i = 0; i < serviceInst.count; i++) {
            const p = serviceInst.objectAt(i);
            if (p && !p.running)
                p.running = true;
        }
    }
    Timer {
        id: refresh
        interval: 1500
        onTriggered: root.poll()
    }
    Timer {
        running: root.watching
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.poll()
    }

    // ---------- contenedores (Ajustes > Entornos, al desplegar Docker) ----------
    property bool wantContainers: false
    property var containers: []   // [{name, info, memory}]
    onWantContainersChanged: if (wantContainers)
        poll()
    Process {
        id: docker
        command: ["docker", "stats", "--no-stream", "--format", "{{.Name}}\t{{.MemUsage}}"]
        stdout: StdioCollector {
            onStreamFinished: root.containers = text.split("\n").filter(l => l !== "").map(l => {
                const [name, memory] = l.split("\t");
                return {name, memory: (memory || "").split("/")[0].trim()};
            })
        }
    }

    // ---------- puertos serie ----------
    // Un solo comando lista los puertos y el modelo de cada uno (udev).
    // El script es fijo (no recibe datos de fuera): `sh -c` es seguro aquí.
    Process {
        id: ls
        command: ["sh", "-c", "for d in /dev/ttyUSB* /dev/ttyACM*; do [ -e \"$d\" ] || continue; m=$(udevadm info --query=property --name=\"$d\" | sed -n 's/^ID_MODEL_FROM_DATABASE=//p;s/^ID_MODEL=//p' | head -n1); echo \"$d|$m\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.electronics)
                    return;
                const info = {};
                const now = [];
                for (const l of text.split("\n").filter(x => x !== "")) {
                    const [dev, model] = l.split("|");
                    now.push(dev);
                    info[dev] = (model || "").replace(/_/g, " ");
                }
                const added = now.filter(d => root.serial.indexOf(d) < 0);
                root.serialInfo = info;
                root.serial = now;
                // En la primera lectura no se anuncia nada (ya estaban conectados).
                if (!root._serialFirst)
                    for (const d of added)
                        root.serialAdded(d);
                root._serialFirst = false;
            }
        }
    }
    property bool _serialFirst: true
    // Se vuelve a listar solo cuando udev avisa de un cambio en tty.
    // stdbuf: que las líneas lleguen al momento aunque la salida sea un tubo.
    Process {
        id: udev
        running: root.electronics
        command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=tty"]
        stdout: SplitParser {
            onRead: line => {
                if (/ (add|remove) .*tty/.test(line))
                    rescan.restart();
            }
        }
        onExited: if (root.electronics)
            udevRetry.start()
    }
    Timer {
        id: udevRetry
        interval: 5000
        onTriggered: udev.running = Qt.binding(() => root.electronics)
    }
    Timer {
        id: rescan
        interval: 300
        onTriggered: {
            if (ls.running)
                rescan.restart();
            else
                ls.running = true;
        }
    }
    readonly property bool electronics: Config.electronics.enabled
    onElectronicsChanged: {
        if (electronics) {
            ls.running = true;
            return;
        }
        udevRetry.stop();
        rescan.stop();
        serial = [];
        serialInfo = ({});
        board = "";
        monitor = false;
        _serialFirst = true;    // al volver a activar no se anuncia lo ya conectado
    }
    Component.onCompleted: if (electronics)
        ls.running = true
}
