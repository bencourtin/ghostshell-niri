pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// NiriSettings: los ajustes de niri. Lo que cambias se guarda en
// Config.niriPrefs; no llega a niri hasta que ves el diff y pulsas Aplicar
// (scripts/niri-settings.py escribe ~/.config/niri/shell-generated.kdl).

Singleton {
    id: root

    property var base: ({values: {}, keys: {}, binds: [], spawns: [], canRollback: false})
    property var plan: ({ok: true, pending: false, diff: "", message: "", id: ""})
    property string message: ""
    property bool loaded: false
    readonly property bool busy: applier.running

    readonly property var prefs: Config.niriPrefs
    function part(name: string): var {
        return prefs[name] ?? ({});
    }
    function store(name: string, id: string, value: var) {
        const next = Object.assign({}, part(name));
        if (value === undefined)
            delete next[id];
        else
            next[id] = value;
        const all = Object.assign({}, prefs);
        all[name] = next;
        Config.niriPrefs = all;
        replan.restart();
    }

    function value(id: string): var {
        return part("values")[id] ?? base.values[id];
    }
    function set(id: string, v: var) {
        store("values", id, v === base.values[id] ? undefined : v);
    }
    function key(id: string): string {
        return part("keys")[id] ?? base.keys[id] ?? "";
    }
    function setKey(id: string, combo: string) {
        store("keys", id, combo === (base.keys[id] ?? "") ? undefined : combo);
    }
    function resetKeys() {
        const all = Object.assign({}, prefs);
        all.keys = {};
        Config.niriPrefs = all;
        replan.restart();
    }

    // Estado que recibe el script.
    function state(): string {
        const spawned = base.spawns.join("\n");
        const startup = [["st.steam", "steam"], ["st.disc", "discord"], ["st.wech", "wechat"], ["st.spot", "spotify"]]
            .filter(a => Config.prefs[a[0]] === true && !spawned.includes(a[1])).map(a => a[0]);
        return JSON.stringify({values: part("values"), keys: part("keys"), edge: Config.barEdge, startup,
            delay: Config.prefs["st.delay"] ?? ""});
    }
    function script(args: var): var {
        return ["/usr/bin/python3", "-I", Quickshell.shellPath("scripts/niri-settings.py"), ...args];
    }
    function parse(text: string): var {
        try {
            return JSON.parse(text);
        } catch (e) {
            return null;
        }
    }

    function refresh() {
        if (!reader.running)
            reader.running = true;
    }
    function check() {
        if (!loaded || planner.running) {
            replan.restart();
            return;
        }
        planner.command = script(["plan", state()]);
        planner.running = true;
    }
    function apply() {
        if (!plan.ok || !plan.pending || applier.running)
            return;
        applier.command = script(["apply", state(), plan.id]);
        applier.running = true;
    }
    function rollback() {
        if (applier.running)
            return;
        applier.command = script(["rollback"]);
        applier.running = true;
    }

    Timer {
        id: replan
        interval: 400
        onTriggered: root.check()
    }
    Process {
        id: reader
        command: root.script(["read", Config.barEdge])
        stdout: StdioCollector {
            onStreamFinished: {
                const data = root.parse(text);
                if (!data || !data.values) {
                    root.message = data?.message ?? "No se pudo leer la configuración de niri";
                    return;
                }
                root.base = data;
                root.loaded = true;
                replan.restart();
            }
        }
    }
    Process {
        id: planner
        stdout: StdioCollector {
            onStreamFinished: root.plan = root.parse(text) ?? root.plan
        }
    }
    Process {
        id: applier
        stdout: StdioCollector {
            onStreamFinished: {
                root.message = root.parse(text)?.message ?? "No se pudo aplicar";
                root.refresh();
            }
        }
    }
}
