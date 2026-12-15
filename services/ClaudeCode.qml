pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// ClaudeCode: estado de las sesiones de Claude Code y sus pedidos de permiso.
//
// scripts/claude-hook.py se conecta a un socket Unix en XDG_RUNTIME_DIR y
// envía una línea JSON por evento. Para un permiso, la conexión queda abierta
// hasta que se responde aquí.
//
// Deliberadamente NO hay IPC ni atajos para permitir: cualquier proceso (el
// propio Claude desde Bash) podría aprobarse a sí mismo. Solo un clic.

Singleton {
    id: root

    readonly property string socketPath: Quickshell.env("NIRI_SHELL_CLAUDE_SOCK")
        || (Quickshell.env("XDG_RUNTIME_DIR") + "/niri-shell-claude.sock")

    property var sessions: ({})   // id -> {project, state, since, ended, steps, last, pids}
    property var pending: []      // pedidos de permiso, en orden de llegada
    property string peek: ""      // vista pasajera: "work" | "done" | "wait"
    property string peekId: ""
    property int serial: 0
    property int viewHeight: 150  // la calcula ClaudeView según el contenido

    readonly property var request: pending[0] ?? null
    readonly property string view: pending.length ? "perm" : (sessions[peekId] ? peek : "")
    readonly property var session: sessions[request?.sid ?? peekId] ?? null
    readonly property var working: Object.keys(sessions).filter(id => sessions[id].state === "working")

    // ---------- textos ----------
    // Los caracteres de control o invisibles se muestran escapados: lo que se
    // ve en la tarjeta tiene que ser lo que se va a ejecutar.
    // (RegExp desde cadena: el analizador de QML rechaza un literal con esos escapes.)
    readonly property var hidden: new RegExp("[\\u0000-\\u0008\\u000b-\\u001f\\u007f-\\u009f\\u00ad\\u200b-\\u200f\\u2028-\\u202e\\u2060-\\u2069\\ufeff]", "g")
    function visible(text: string): string {
        return text.replace(hidden, c => "\\u" + c.charCodeAt(0).toString(16).padStart(4, "0"));
    }
    // Texto completo de lo que pide, sin recortar.
    function detail(tool: string, input: var): string {
        if (tool === "Bash" && input?.command)
            return visible(input.command);
        return visible(JSON.stringify(input ?? {}, null, 2));
    }
    function step(tool: string, input: var): string {
        const what = input?.command ?? input?.file_path?.split("/").pop() ?? input?.pattern ?? input?.url ?? "";
        return visible(tool + " " + String(what).split("\n")[0]).slice(0, 80);
    }

    // ---------- eventos ----------
    function update(id: string, changes: var) {
        const next = Object.assign({}, sessions);
        next[id] = Object.assign({project: "", state: "working", since: Date.now(), ended: 0, steps: [], last: "", pids: []}, next[id], changes);
        sessions = next;
    }
    function show(kind: string, id: string, ms: int) {
        peek = kind;
        peekId = id;
        hide.interval = ms;
        hide.restart();
    }
    function dismiss() {
        hide.stop();
        peek = "";
    }
    // Pedidos que ya se resolvieron por otro lado: soltar el hook sin decidir.
    function release(match: var) {
        for (const r of pending.filter(match))
            reply(r, "");
    }

    function handle(socket: var, msg: var) {
        const id = msg.session_id;
        if (!id)
            return;
        const base = {project: (msg.cwd || "").split("/").pop() || "~", pids: msg.pids || []};
        const known = sessions[id];
        switch (msg.event) {
        case "UserPromptSubmit":
            release(r => r.sid === id);
            update(id, Object.assign(base, {state: "working", since: Date.now(), steps: [], last: ""}));
            if (!GameMode.active)
                show("work", id, 3000);
            break;
        case "PreToolUse":
            update(id, Object.assign(base, {state: "working", steps: [...(known?.steps ?? []), {text: step(msg.tool_name, msg.tool_input), done: false}].slice(-3)}));
            break;
        case "PostToolUse": {
            const input = JSON.stringify(msg.tool_input);
            release(r => r.sid === id && r.tool === msg.tool_name && r.input === input);
            const text = step(msg.tool_name, msg.tool_input);
            update(id, Object.assign(base, {steps: (known?.steps ?? []).map(s => s.text === text ? {text, done: true} : s)}));
            break;
        }
        case "PermissionRequest":
            update(id, base);
            serial += 1;
            pending = [...pending, {
                key: serial, sid: id, socket, tool: msg.tool_name,
                input: JSON.stringify(msg.tool_input),
                about: visible(String(msg.tool_input?.description ?? msg.tool_input?.file_path ?? "")),
                detail: detail(msg.tool_name, msg.tool_input)
            }];
            break;
        case "Waiting":
            update(id, base);
            show("wait", id, 15000);
            break;
        case "Stop": {
            release(r => r.sid === id);
            update(id, Object.assign(base, {state: "done", ended: Date.now(), last: visible(msg.last_message || "")}));
            // Los turnos cortos no interrumpen.
            const took = Date.now() - sessions[id].since;
            if (took >= 20000 && !Notifs.dnd && Prefs.value("ap.cc"))
                show("done", id, 20000);
            else if (peekId === id)
                dismiss();
            break;
        }
        case "SessionEnd": {
            release(r => r.sid === id);
            const next = Object.assign({}, sessions);
            delete next[id];
            sessions = next;
            break;
        }
        }
    }

    // behavior: "allow", "deny" o "" (no decidir: se pregunta en la terminal).
    function reply(req: var, behavior: string) {
        if (!pending.includes(req))
            return;
        pending = pending.filter(r => r !== req);
        if (req.socket?.connected) {
            req.socket.write(JSON.stringify({behavior}) + "\n");
            req.socket.flush();
        }
    }
    // El hook se fue (respondido en la terminal, o Claude lo canceló).
    function gone(socket: var) {
        if (pending.some(r => r.socket === socket))
            pending = pending.filter(r => r.socket !== socket);
    }

    // Enfocar la ventana cuyo proceso es un antecesor del hook.
    function focusTerminal(id: string) {
        for (const pid of sessions[id]?.pids ?? []) {
            const w = Object.values(Niri.windows).find(w => w.pid === pid);
            if (w) {
                Niri.focusWindow(w.id);
                return;
            }
        }
    }

    Timer {
        id: hide
        onTriggered: root.peek = ""
    }

    SocketServer {
        active: true
        path: root.socketPath
        handler: Component {
            Socket {
                id: client
                parser: SplitParser {
                    onRead: line => {
                        try {
                            root.handle(client, JSON.parse(line));
                        } catch (e) {
                            console.warn("ClaudeCode: mensaje no válido:", e);
                        }
                    }
                }
                onConnectedChanged: if (!connected)
                    root.gone(client)
            }
        }
    }
}
