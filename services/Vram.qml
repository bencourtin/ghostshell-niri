pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Vram: quién ocupa la memoria de la GPU y cómo liberar los modelos de Ollama.
//
// Solo mide mientras el menú de juego o la vista de VRAM están abiertos.
//   nvidia-smi pmon    memoria por proceso (incluye los gráficos)
//   grep en environ    cuáles de esos procesos son un juego de Steam
//   Ollama /api/ps     modelos cargados; keep_alive: 0 los descarga

Singleton {
    id: root

    readonly property string api: "http://127.0.0.1:11434/api/"
    readonly property bool watching: Panels.current === "games" || Panels.current === "vram"
    property bool ollamaUp: false
    property var models: []        // [{name, mb}] cargados
    property var unloaded: []      // nombres descargados desde aquí
    property var processes: []     // [{pid, mb, name}]
    property var gamePids: []

    onWatchingChanged: SysStats.watchers += watching ? 1 : -1

    function total(list: var): real {
        return list.reduce((t, p) => t + p.mb, 0);
    }
    // Filas de la vista de detalle. "Escritorio y apps" es el resto, para que
    // sumen lo que informa la tarjeta.
    readonly property var rows: {
        const used = SysStats.gpu?.memUsed ?? 0;
        const llm = processes.filter(p => /ollama/i.test(p.name));
        const game = processes.filter(p => gamePids.includes(p.pid));
        const rows = [];
        const llmMb = Math.max(total(llm), total(models));
        if (llmMb > 0)
            rows.push({name: (models.map(m => m.name).join(", ") || "modelo") + " · Ollama", mb: llmMb, kind: "llm"});
        if (game.length)
            rows.push({name: "Juego", mb: total(game), kind: "game"});
        rows.push({name: "Escritorio y apps", mb: Math.max(0, used - total(rows)), kind: "desktop"});
        return rows;
    }

    function request(method: string, path: string, body: var, done: var) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState === XMLHttpRequest.DONE && done)
                done(xhr.status === 200 ? xhr.responseText : null);
        };
        xhr.open(method, api + path);
        xhr.send(body ? JSON.stringify(body) : null);
    }
    function refreshModels(then: var) {
        request("GET", "ps", null, text => {
            let list = [];
            try {
                list = (JSON.parse(text).models || []).map(m => ({name: m.name, mb: (m.size_vram || 0) / 1048576}));
                root.ollamaUp = true;
            } catch (e) {
                root.ollamaUp = false;
            }
            root.models = list;
            if (then)
                then(list);
        });
    }
    function unload() {
        refreshModels(list => {
            for (const m of list)
                request("POST", "generate", {model: m.name, keep_alive: 0}, () => root.refreshModels(null));
            if (list.length)
                root.unloaded = list.map(m => m.name);
        });
    }
    function reload() {
        for (const name of unloaded)
            request("POST", "generate", {model: name}, () => root.refreshModels(null));
        unloaded = [];
    }

    Process {
        id: pmon
        command: ["nvidia-smi", "pmon", "-c", "1", "-s", "m"]
        stdout: StdioCollector {
            onStreamFinished: {
                // gpu pid type fb ccpm command
                root.processes = text.split("\n").filter(l => l && !l.startsWith("#")).map(l => l.trim().split(/\s+/))
                    .filter(f => f.length >= 6 && f[1] !== "-").map(f => ({pid: Number(f[1]), mb: Number(f[3]) || 0, name: f.slice(5).join(" ")}));
                if (root.processes.length && !games.running) {
                    // Arreglo fijo + números de PID: sin shell. 769 es el propio cliente de Steam.
                    games.command = ["grep", "-s", "-l", "-z", "-P", "^SteamAppId=(?!0$|769$)\\d+$"].concat(root.processes.map(p => "/proc/" + p.pid + "/environ"));
                    games.running = true;
                }
            }
        }
    }
    Process {
        id: games
        stdout: StdioCollector {
            onStreamFinished: root.gamePids = text.split("\n").filter(l => l).map(l => Number(l.split("/")[2]))
        }
    }
    Timer {
        running: root.watching
        interval: 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!pmon.running)
                pmon.running = true;
            root.refreshModels(null);
        }
    }
}
