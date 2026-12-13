pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// DevInfo: datos de la pestaña Dev del dashboard.
//
//   repos     [{name, path, branch, changes, ok}]  git status de Config.dashboard.repos
//   containers [{name, status, ports}]             docker ps
//   serial    ["/dev/ttyUSB0", ...] + serialInfo {dev: "modelo"}
//   ollama    { running, models: [{name, vram (GB)}] }  API local :11434
//
// git/docker/ollama se consultan cada 5 s solo con la pestaña Dev abierta
// (`watching`). Los puertos serie se revisan siempre cada 2 s (un `ls`
// barato), porque al conectar uno la isla central lo anuncia.

Singleton {
    id: root

    property bool watching: false
    property var repos: []
    property var containers: []
    property bool dockerOk: true
    property var serial: []
    property var serialInfo: ({})
    property var ollama: ({
            running: false,
            models: []
        })

    signal serialAdded(string dev)

    // ---------- git ----------
    // Un proceso por repo; los resultados se juntan en _repoMap.
    property var _repoMap: ({})
    Instantiator {
        id: gitInst
        model: Config.dashboard.repos
        delegate: Process {
            required property string modelData
            command: ["git", "-C", modelData, "status", "--porcelain=v1", "--branch"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const lines = text.split("\n").filter(l => l !== "");
                    const head = lines[0] ?? "";
                    // "## master...origin/master [ahead 1]" o "## No commits yet on master"
                    const branch = (head.match(/^## (?:No commits yet on )?([^.\s]+)/) || [0, "?"])[1];
                    const m = Object.assign({}, root._repoMap);
                    m[modelData] = {
                        name: modelData.split("/").pop(),
                        path: modelData,
                        branch,
                        changes: Math.max(0, lines.length - 1),
                        ok: head.startsWith("##")
                    };
                    root._repoMap = m;
                    root.repos = Config.dashboard.repos.map(r => root._repoMap[r]).filter(Boolean);
                }
            }
        }
    }
    function pollGit() {
        for (let i = 0; i < gitInst.count; i++) {
            const p = gitInst.objectAt(i);
            if (p && !p.running)
                p.running = true;
        }
    }

    // ---------- docker ----------
    Process {
        id: docker
        command: ["docker", "ps", "--format", "{{.Names}}\t{{.Status}}\t{{.Ports}}"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.containers = text.split("\n").filter(l => l !== "").map(l => {
                    const [name, status, ports] = l.split("\t");
                    // "0.0.0.0:5432->5432/tcp, ..." -> ":5432"
                    const port = (ports || "").match(/:(\d+)->/);
                    return {
                        name,
                        status: status.startsWith("Up") ? "activo" : status,
                        port: port ? ":" + port[1] : ""
                    };
                });
            }
        }
        onExited: code => root.dockerOk = code === 0
    }

    // ---------- ollama ----------
    function pollOllama() {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status === 200) {
                const d = JSON.parse(xhr.responseText);
                root.ollama = {
                    running: true,
                    models: (d.models || []).map(m => ({
                                name: m.name,
                                vram: (m.size_vram || 0) / 1e9
                            }))
                };
            } else {
                root.ollama = {
                    running: false,
                    models: []
                };
            }
        };
        xhr.open("GET", "http://127.0.0.1:11434/api/ps");
        xhr.send();
    }

    Timer {
        running: root.watching
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.pollGit();
            if (!docker.running)
                docker.running = true;
            root.pollOllama();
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
        running: true
        command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=tty"]
        stdout: SplitParser {
            onRead: line => {
                if (/ (add|remove) .*tty/.test(line))
                    rescan.restart();
            }
        }
        onExited: udevRetry.start()
    }
    Timer {
        id: udevRetry
        interval: 5000
        onTriggered: udev.running = true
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
    Component.onCompleted: ls.running = true
}
