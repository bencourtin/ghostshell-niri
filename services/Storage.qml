pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Storage: uso del disco principal por categoría (Ajustes > Almacenamiento).
//
//   total, used, free     del sistema de archivos de / (df), en bytes
//   categories            [{id, name, bytes, items: [{name, where, bytes, path, deletable}]}]
//   scanning              true mientras du está midiendo
//
// Cada categoría suma lo que mide `du -sb` en sus carpetas. "Otros" es lo
// usado que no cae en ninguna (incluye instantáneas de btrfs, otros usuarios,
// etc.). du se lanza solo al abrir la sección (scan()), uno tras otro, y
// puede tardar unos segundos con bibliotecas grandes (Steam).
//
// Modelos de IA: cada carpeta models--* del hub de Hugging Face y cada modelo
// de Ollama (API local). Se pueden borrar, siempre con confirmación (la pide
// la interfaz): Hugging Face = scripts/hf-rm.sh; Ollama = `ollama rm`.

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    property real total: 0
    property real used: 0
    property real free: 0
    property bool scanning: false
    property var sizes: ({})      // ruta -> bytes
    property var hfModels: []     // [{name, path}]
    property var ollamaModels: [] // [{name, bytes}]

    // Carpetas por categoría (las que no existen se ignoran).
    readonly property var groups: [
        {
            id: "sys",
            name: "Sistema y paquetes",
            items: [["/usr", "paquetes"], ["/var", "registros y paquetes en caché"]]
        },
        {
            id: "games",
            name: "Juegos",
            items: [[home + "/.local/share/Steam", "biblioteca de Steam"], [home + "/Games", "otros juegos"], [home + "/.local/share/PrismLauncher", "Minecraft (Prism)"]]
        },
        {
            id: "ai",
            name: "Modelos de IA",
            items: []
        },
        {
            id: "dev",
            name: "Proyectos",
            items: [[home + "/proyectos", "repos"], [home + "/Projects", "repos y entornos virtuales"], [home + "/cachyos-hyprland-rice", "el rice"]]
        },
        {
            id: "media",
            name: "Fotos y videos",
            items: [[home + "/Videos", "videos"], [home + "/Pictures", "imágenes"], [home + "/Music", "música"]]
        },
        {
            id: "cache",
            name: "Caché y temporales",
            items: [[home + "/.cache", "se puede limpiar (sin contar modelos)"]]
        }
    ]

    function fmt(b: real): string {
        if (b >= 1e12)
            return (b / 1e12).toFixed(2).replace(".", ",") + " TB";
        if (b >= 1e9)
            return (b / 1e9).toFixed(1).replace(".", ",") + " GB";
        if (b >= 1e6)
            return Math.round(b / 1e6) + " MB";
        return Math.round(b / 1e3) + " KB";
    }

    // Lista final, con tamaños medidos hasta ahora.
    readonly property var categories: {
        const out = [];
        let known = 0;
        const hfTotal = hfModels.reduce((t, m) => t + (sizes[m.path] ?? 0), 0);
        for (const g of groups) {
            let items;
            if (g.id === "ai") {
                items = hfModels.map(m => ({
                            name: m.name,
                            where: "Hugging Face",
                            bytes: sizes[m.path] ?? -1,
                            path: m.path,
                            kind: "hf",
                            deletable: true
                        })).concat(ollamaModels.map(m => ({
                            name: m.name,
                            where: "Ollama",
                            bytes: m.bytes,
                            path: m.name,
                            kind: "ollama",
                            deletable: true
                        })));
            } else {
                items = g.items.filter(([p]) => (sizes[p] ?? 0) !== 0).map(([p, where]) => ({
                            name: p.replace(home, "~"),
                            where,
                            bytes: g.id === "cache" && p === home + "/.cache" ? Math.max(0, (sizes[p] ?? 0) - hfTotal) : (sizes[p] ?? -1),
                            path: p,
                            kind: "dir",
                            deletable: false
                        }));
            }
            const bytes = items.reduce((t, i) => t + Math.max(0, i.bytes), 0);
            known += bytes;
            out.push({
                id: g.id,
                name: g.name,
                bytes,
                items
            });
        }
        out.push({
            id: "other",
            name: "Otros",
            bytes: Math.max(0, used - known),
            items: [{
                    name: "Resto del disco",
                    where: "sin clasificar (instantáneas, otros usuarios…)",
                    bytes: Math.max(0, used - known),
                    deletable: false,
                    kind: "dir"
                }]
        });
        return out;
    }

    // ---------- medir ----------
    property var _queue: []
    function scan() {
        if (scanning)
            return;
        scanning = true;
        df.running = true;
        hfList.running = true;
        pollOllama();
    }
    function measure(paths) {
        _queue = paths.slice();
        nextDu();
    }
    function nextDu() {
        if (_queue.length === 0) {
            scanning = false;
            return;
        }
        const q = _queue.slice();
        du.target = q.shift();
        _queue = q;
        du.running = true;
    }

    Process {
        id: df
        command: ["df", "-B1", "--output=size,used,avail", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.split("\n")[1].trim().split(/\s+/).map(Number);
                root.total = v[0];
                root.used = v[1];
                root.free = v[2];
            }
        }
    }

    // Modelos de Hugging Face: carpetas models--autor--nombre del hub.
    Process {
        id: hfList
        command: ["find", Config.storage.hfHub, "-mindepth", "1", "-maxdepth", "1", "-type", "d", "-name", "models--*"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.hfModels = text.split("\n").filter(l => l !== "").sort().map(p => ({
                            path: p,
                            name: p.split("/").pop().replace(/^models--/, "").replace(/--/g, "/")
                        }));
                // Medir todo: categorías + cada modelo.
                const paths = [];
                for (const g of root.groups)
                    for (const [p] of g.items)
                        paths.push(p);
                for (const m of root.hfModels)
                    paths.push(m.path);
                root.measure(paths);
            }
        }
        // Sin hub (no existe la carpeta): medir igual las categorías.
        onExited: code => {
            if (code !== 0)
                // (QML no tiene flatMap.)
                root.measure(root.groups.reduce((all, g) => all.concat(g.items.map(i => i[0])), []));
        }
    }

    Process {
        id: du
        property string target: ""
        // Errores de permisos (/var) se ignoran: du sigue y da un total parcial.
        // Los modelos de Hugging Face se miden siguiendo enlaces (-L): sus pesos
        // están en un almacén compartido al que la carpeta solo apunta.
        command: ["du", target.startsWith(Config.storage.hfHub + "/models--") ? "-sbL" : "-sb", target]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(text.split("\t")[0]);
                const s = Object.assign({}, root.sizes);
                s[du.target] = isNaN(n) ? 0 : n;
                root.sizes = s;
            }
        }
        stderr: StdioCollector {}
        onExited: root.nextDu()
    }

    function pollOllama() {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            root.ollamaModels = xhr.status === 200 ? (JSON.parse(xhr.responseText).models || []).map(m => ({
                            name: m.name,
                            bytes: m.size
                        })) : [];
        };
        xhr.open("GET", "http://127.0.0.1:11434/api/tags");
        xhr.send();
    }

    // ---------- borrar (la confirmación la pide la interfaz) ----------
    function remove(item) {
        if (item.kind === "hf") {
            // Defensa: solo carpetas models--* directamente dentro del hub.
            const hub = Config.storage.hfHub.replace(/\/$/, "");
            const okPath = item.path.startsWith(hub + "/models--") && item.path.indexOf("/", hub.length + 1) < 0 && item.path.indexOf("..") < 0;
            if (!okPath) {
                console.warn("Storage: ruta rechazada", item.path);
                return;
            }
            // El script borra la carpeta y los pesos del almacén compartido
            // que solo usa este modelo (ver scripts/hf-rm.sh).
            rm.command = [Quickshell.shellDir + "/scripts/hf-rm.sh", hub, item.path];
        } else if (item.kind === "ollama") {
            rm.command = ["ollama", "rm", item.path];
        } else {
            return;
        }
        rm.running = true;
    }
    Process {
        id: rm
        onExited: {
            root.scanning = false;
            root.scan();
        }
    }
}
