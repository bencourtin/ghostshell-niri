pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.components

// Focus: Pomodoro y modo enfoque. 4 rondas de trabajo con descanso entre ellas.
//
//   work   retiene avisos (si "No molestar") y silencia Discord (si está activo)
//   break  todo restaurado
//
// El estado se guarda en focus.json: si el shell se cierra a media sesión, al
// volver se restaura lo que se cambió (PipeWire recuerda el silencio por app).
// Discord se reconoce solo por el nombre de su flujo de audio; no se usa su
// API ni se lee nada suyo.
//
// IPC: qs ipc -p ~/proyectos/niri-shell call focus start|pause|skip|end

Singleton {
    id: root

    readonly property bool enabled: Prefs.value("fo.on")
    property string phase: ""           // "" | work | break
    property bool paused: false
    property real endsAt: 0
    property int left: 0                // ms que quedan (vale en pausa)
    property int total: 1
    property int round: 1
    property int held: 0
    property bool muting: false         // hay un silencio nuestro por deshacer
    property int linked: 0              // pid del "claude" que la empezó (0 = a mano)
    property var log: ({})              // proyecto -> segundos de enfoque
    property int summary: 0             // retenidas del último bloque

    readonly property bool active: phase !== ""
    readonly property bool working: phase === "work" && !paused
    readonly property bool holding: working && Prefs.value("fo.dnd")
    readonly property string clockText: {
        const s = Math.ceil(left / 1000);
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0");
    }
    readonly property real fraction: active ? 1 - left / total : 0

    function minutes(kind: string): int {
        return Prefs.value(kind === "work" ? "fo.dur" : "fo.brk") * 60000;
    }
    function enter(kind: string, running: bool) {
        phase = kind;
        total = minutes(kind);
        left = total;
        paused = !running;
        endsAt = Date.now() + total;
        save();
    }
    function start() {
        if (!enabled || active)
            return;
        round = 1;
        held = 0;
        linked = 0;
        enter("work", true);
    }
    function toggle() {
        if (!active)
            return;
        if (paused)
            endsAt = Date.now() + left;
        else
            left = Math.max(0, endsAt - Date.now());
        paused = !paused;
        save();
    }
    function report() {
        if (held > 0) {
            summary = held;
            IslandState.show("fsum", null);
        }
        held = 0;
    }
    // Fin de un bloque, o "Saltar".
    function advance() {
        if (phase === "work") {
            report();
            if (round >= 4)
                end();
            else
                enter("break", true);
        } else if (phase === "break") {
            round += 1;
            // La siguiente ronda espera a que la empieces.
            enter("work", false);
        }
    }
    function end() {
        if (!active)
            return;
        report();
        phase = "";
        paused = false;
        linked = 0;
        left = 0;
        save();
    }
    function setLength() {
        if (!active)
            return;
        total = minutes(phase);
        left = total;
        endsAt = Date.now() + total;
        save();
    }
    function noteHeld() {
        held += 1;
        save();
    }
    function save() {
        store.save({phase, paused, endsAt, left, total, round, held, muting, linked, log});
    }

    Timer {
        interval: 500
        repeat: true
        running: root.active && !root.paused
        onTriggered: {
            root.left = Math.max(0, root.endsAt - Date.now());
            if (root.left === 0)
                root.advance();
        }
    }
    onEnabledChanged: if (!enabled) end()

    // ---------- silenciar Discord ----------
    readonly property bool wantMute: working && Prefs.value("fo.mute")
    readonly property var outputs: wantMute || muting
        ? Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream) : []
    readonly property var voices: outputs.filter(n => n.ready && n.audio
        && /discord|vesktop/i.test((n.properties["application.process.binary"] ?? "") + " " + (n.properties["application.name"] ?? "")))
    PwObjectTracker {
        objects: root.outputs
    }
    function syncMute() {
        if (!store.ready)
            return;
        if (wantMute) {
            for (const node of voices) {
                if (node.audio.muted)
                    continue;
                node.audio.muted = true;
                muting = true;
                save();
            }
        } else if (muting && voices.length > 0) {
            for (const node of voices)
                node.audio.muted = false;
            muting = false;
            save();
        }
    }
    onWantMuteChanged: Qt.callLater(syncMute)
    onVoicesChanged: Qt.callLater(syncMute)
    // Las propiedades de audio tardan en estar listas tras rastrear el nodo.
    Timer {
        interval: 1000
        repeat: true
        running: root.wantMute || root.muting
        onTriggered: root.syncMute()
    }

    // ---------- vínculo con Claude Code ----------
    // Solo mira los procesos "claude" y en qué repo está su carpeta. Una sesión
    // nueva empieza el enfoque; al cerrarse esa sesión, termina.
    property var seen: null             // pids ya vistos; null = todavía no se miró
    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: root.enabled && Prefs.value("fo.cc")
        onTriggered: if (!finder.running) finder.running = true
        onRunningChanged: if (!running) root.seen = null
    }
    Process {
        id: finder
        command: ["python3", Quickshell.shellPath("scripts/project.py"), "claude"]
        stdout: StdioCollector {
            onStreamFinished: {
                let found = [];
                try {
                    found = JSON.parse(text);
                } catch (e) {
                    return;
                }
                const fresh = root.seen === null ? [] : found.filter(x => !root.seen.includes(x.pid));
                root.seen = found.map(x => x.pid);
                if (fresh.length > 0 && !root.active) {
                    root.start();
                    root.linked = fresh[0].pid;
                    root.save();
                } else if (root.linked && !root.seen.includes(root.linked)) {
                    root.end();
                }
                const session = found.find(x => x.pid === root.linked) ?? found[0];
                if (root.working && session) {
                    const next = Object.assign({}, root.log);
                    next[session.root] = (next[session.root] ?? 0) + 5;
                    root.log = next;
                    root.save();
                }
            }
        }
    }

    JsonStore {
        id: store
        file: "focus.json"
        fallback: ({})
        onLoaded: d => {
            root.muting = d.muting ?? false;
            root.log = d.log ?? {};
            // Una sesión que venció con el shell cerrado se da por terminada.
            if (d.phase && (d.paused || d.endsAt > Date.now())) {
                root.round = d.round;
                root.total = d.total;
                root.held = d.held;
                root.linked = d.linked ?? 0;
                root.endsAt = d.endsAt;
                root.left = d.paused ? d.left : d.endsAt - Date.now();
                root.paused = d.paused;
                root.phase = d.phase;
            }
            Qt.callLater(root.syncMute);
        }
    }

    IpcHandler {
        target: "focus"
        function start(): string { root.start(); return root.phase || "desactivado"; }
        function pause(): string { root.toggle(); return root.paused ? "en pausa" : "corriendo"; }
        function skip(): string { root.advance(); return root.phase || "sin sesión"; }
        function end(): string { root.end(); return "ok"; }
    }
}
