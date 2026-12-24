pragma Singleton
import QtQuick
import Quickshell

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Sessions: sesiones de trabajo del lanzador (@). Una sesión aplica un perfil,
// enciende enfoque / no molestar / modo juego / repetición y abre unas apps,
// cada una en su escritorio. Se editan en Ajustes > Lanzador.
//
// Cada app es una línea "escritorio orden", por ejemplo:
//   1 zed ~/proyectos/niri-shell
//   firefox                          (sin número: donde estés)
//
// Las órdenes se ejecutan con sus argumentos separados, sin pasar por un shell.
// niri no permite decir en qué escritorio nacerá una ventana: se espera a que
// aparezca una ventana nueva de esa app y se mueve (sin llevarse el foco).

Singleton {
    id: root

    readonly property var list: Array.from(Config.launcher.sessions ?? [])
    property var waiting: []       // [{match, ws, until}]
    property var known: ({})       // ventanas que ya existían o ya se atendieron
    property string note: ""

    // Separa por espacios, respetando comillas; "~" al principio es tu carpeta.
    function split(line: string): var {
        const home = Quickshell.env("HOME");
        return (line.match(/"[^"]*"|'[^']*'|\S+/g) ?? []).map(w => /^(".*"|'.*')$/.test(w) ? w.slice(1, -1) : w)
            .map(w => w.replace(/^~(?=\/|$)/, home));
    }
    function parse(line: string): var {
        const m = line.trim().match(/^(?:(\d{1,2})\s+)?(.+)$/);
        if (!m)
            return null;
        const argv = split(m[2]);
        return argv.length ? {ws: m[1] ? Number(m[1]) : 0, argv: argv, name: argv[0].split("/").pop().toLowerCase()} : null;
    }
    function apps(session): var {
        return Array.from(session.apps ?? []).map(parse).filter(Boolean);
    }
    // zed y otros viven en ~/.local/bin, que no siempre está en el PATH de niri.
    function spawn(argv: var) {
        Quickshell.execDetached(["sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec \"$@\"", "sh"].concat(argv));
    }

    function start(session) {
        if (session.profile && Profiles.list.some(p => p.id === session.profile))
            Profiles.request(session.profile);
        if (session.dnd)
            Config.general.doNotDisturb = true;
        if (session.game)
            GameMode.expectGame();
        if (session.replay && !Capture.replaying)
            Capture.toggleReplay();
        if (session.focus)
            Focus.start();
        const seen = {};
        for (const id of Object.keys(Niri.windows))
            seen[id] = true;
        known = seen;
        const wait = [];
        for (const app of apps(session)) {
            // Ya abierta y sin nada concreto que abrir: se deja como está.
            if (app.argv.length === 1 && Object.values(Niri.windows).some(w => (w.app_id || "").toLowerCase().includes(app.name)))
                continue;
            spawn(app.argv);
            if (app.ws > 0)
                wait.push({match: app.name, ws: app.ws, until: Date.now() + 30000});
        }
        waiting = wait;
    }

    Connections {
        target: Niri
        enabled: root.waiting.length > 0
        function onWindowsChanged() {
            const now = Date.now();
            let left = root.waiting.filter(w => w.until > now);
            for (const w of Object.values(Niri.windows)) {
                // Algunas ventanas nacen sin app_id y lo ponen un instante después.
                if (root.known[w.id] || !w.app_id)
                    continue;
                root.known[w.id] = true;
                const hit = left.find(x => w.app_id.toLowerCase().includes(x.match));
                if (!hit)
                    continue;
                left = left.filter(x => x !== hit);
                Niri.action("move-window-to-workspace", "--window-id", w.id, "--focus", "false", hit.ws);
            }
            root.waiting = left;
        }
    }
}
