pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Chat: conversación con IA usando las CLI oficiales con TU plan (uso personal).
//
// Proveedores:
//   claude  claude -p  (Claude Code)       streaming por fragmentos de texto
//   gpt     codex exec --json (Codex CLI)  un mensaje completo por turno
//   gemini / local: no instalados en este equipo (la interfaz los atenúa)
//
// Reglas del handoff que se cumplen aquí:
//   * nunca se leen ni reutilizan tokens OAuth: cada CLI usa su propia sesión;
//   * el mensaje va como argumento en el arreglo de Process, nunca por `sh -c`;
//   * sin herramientas ("off") o solo lectura ("readonly");
//   * ANTHROPIC_API_KEY / OPENAI_API_KEY se QUITAN del entorno del proceso:
//     si existieran, la CLI cobraría a la API en vez de usar el plan.
//
// Las CLI corren en ~/.local/state/niri-shell/chat (carpeta vacía), así no
// leen el CLAUDE.md ni el repo de ninguna carpeta tuya.
//
// Conversación: el primer mensaje crea una sesión de la CLI; los siguientes la
// continúan (claude --resume <id>, codex exec resume <id>). "Nueva" la olvida.
//
//   Chat.messages   [{role: "user"|"assistant", text, provider, model, error}]
//   Chat.busy       esperando respuesta
//   Chat.send(texto), Chat.stop(), Chat.reset()

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string workDir: home + "/.local/state/niri-shell/chat"
    readonly property string historyPath: workDir + "/history.json"

    // ---------- proveedores ----------
    // Modelos: los alias que acepta cada CLI (Claude Code los resuelve a la
    // última versión; el nombre real se muestra al responder). Para Codex, ""
    // = el modelo por defecto de la CLI, más los que confirma `codex`.
    property var installed: ({})   // bin -> bool
    readonly property var providers: [
        {
            id: "claude",
            name: "Claude",
            bin: "claude",
            via: "claude -p",
            color: "#b4552d",
            models: [["opus", "Opus", "Trabajo complejo"], ["sonnet", "Sonnet", "Uso diario"], ["haiku", "Haiku", "Respuestas rápidas"], ["fable", "Fable", "Problemas difíciles"]]
        },
        {
            id: "gpt",
            name: "ChatGPT",
            bin: "codex",
            via: "codex exec",
            color: "#0f7a63",
            models: [["", "Por defecto", "El que use Codex"]].concat(codexModels.map(m => [m.slug, m.name, m.desc]))
        },
        {
            id: "gemini",
            name: "Gemini",
            bin: "agy",
            via: "agy -p",
            color: "#3b63c4",
            models: []
        },
        {
            id: "local",
            name: "Local",
            bin: "ollama",
            via: "ollama",
            color: "#6f5d00",
            models: []
        }
    ]
    // Las descripciones de Codex vienen en inglés: se resumen.
    function spanish(text: string): string {
        if (/legacy|previous generation/i.test(text))
            return "Generación anterior";
        if (/affordable|simpler|easier/i.test(text))
            return "Rápido y económico";
        if (/everyday|go-to/i.test(text))
            return "Uso diario";
        if (/visual|computer use/i.test(text))
            return "Visión y uso del equipo";
        return text;
    }

    // ---------- modelos de Codex ----------
    // Codex guarda la lista real (la de su selector) en ~/.codex/models_cache.json:
    // se muestran los de visibility "list", por prioridad, con sus niveles de esfuerzo.
    property var codexModels: []
    FileView {
        path: root.home + "/.codex/models_cache.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.codexModels = (JSON.parse(text()).models || []).filter(m => m.visibility === "list").sort((a, b) => a.priority - b.priority).map(m => ({
                            slug: m.slug,
                            name: m.display_name,
                            desc: root.spanish(m.description || ""),
                            efforts: (m.supported_reasoning_levels || []).map(r => r.effort),
                            defaultEffort: m.default_reasoning_level
                        }));
            } catch (e) {
                console.warn("Chat: no se pudo leer models_cache.json de Codex");
            }
        }
    }

    // ---------- esfuerzo ----------
    // Claude Code: --effort low|medium|high|xhigh|max (claude --help).
    // Codex: -c model_reasoning_effort=<nivel>, con los niveles de cada modelo.
    readonly property var effortNames: ({
            low: "Bajo",
            medium: "Medio",
            high: "Alto",
            xhigh: "Extra",
            max: "Máx",
            ultra: "Ultra"
        })
    readonly property var effortHints: ({
            low: "respuesta veloz",
            medium: "equilibrado",
            high: "razona más",
            xhigh: "a fondo",
            max: "sin ahorrar",
            ultra: "el máximo del modelo"
        })
    readonly property var efforts: {
        if (Config.ai.provider === "claude")
            return ["low", "medium", "high", "xhigh", "max"];
        const m = codexModels.find(x => x.slug === Config.ai.gptModel);
        if (m)
            return m.efforts;
        // Modelo por defecto: los niveles comunes a todos.
        return codexModels.length ? codexModels[0].efforts : ["low", "medium", "high"];
    }
    readonly property string currentEffort: Config.ai.provider === "gpt" ? Config.ai.gptEffort : Config.ai.claudeEffort
    function setEffort(e: string) {
        if (Config.ai.provider === "gpt")
            Config.ai.gptEffort = e;
        else
            Config.ai.claudeEffort = e;
    }
    function effortLabel(): string {
        return currentEffort ? (effortNames[currentEffort] ?? currentEffort) : "por defecto";
    }

    // Habilitados en este hito (decisión del usuario): Claude y ChatGPT.
    readonly property var enabledIds: ["claude", "gpt"]

    function provider(id: string): var {
        return providers.find(p => p.id === id) ?? providers[0];
    }
    function available(id: string): bool {
        return enabledIds.indexOf(id) >= 0 && installed[provider(id).bin] === true;
    }
    readonly property var current: provider(Config.ai.provider)
    readonly property string currentModel: Config.ai.provider === "gpt" ? Config.ai.gptModel : Config.ai.claudeModel
    function setModel(m: string) {
        if (Config.ai.provider === "gpt") {
            Config.ai.gptModel = m;
            // Si el modelo nuevo no acepta el esfuerzo elegido, volver al por defecto.
            if (Config.ai.gptEffort && efforts.indexOf(Config.ai.gptEffort) < 0)
                Config.ai.gptEffort = "";
        } else {
            Config.ai.claudeModel = m;
        }
    }
    function modelLabel(): string {
        const m = current.models.find(x => x[0] === currentModel);
        return m ? m[1] : (currentModel || "por defecto");
    }

    // ---------- estado ----------
    property var messages: []
    property bool busy: false
    // Sesión de la CLI por proveedor (cambiar de proveedor empieza otra).
    property var sessions: ({})
    // Último modelo real informado por la CLI (p. ej. "claude-sonnet-5-5").
    property string resolvedModel: ""

    function push(m) {
        messages = messages.concat([m]);
    }
    function updateLast(patch) {
        const list = messages.slice();
        list[list.length - 1] = Object.assign({}, list[list.length - 1], patch);
        messages = list;
    }

    function reset() {
        stop();
        messages = [];
        sessions = ({});
        saveHistory();
    }

    function stop() {
        if (proc.running)
            proc.running = false;
        if (busy) {
            busy = false;
            updateLast({
                text: (messages[messages.length - 1]?.text || "") + "\n[detenido]",
                error: false
            });
        }
    }

    function uuid(): string {
        return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, c => {
            const r = Math.random() * 16 | 0;
            return (c === "x" ? r : (r & 3 | 8)).toString(16);
        });
    }

    function send(text: string) {
        text = text.trim();
        if (text === "" || busy)
            return;
        const pid = Config.ai.provider;
        const file = FileTray.attached;
        if (file) {
            const problem = file.kind === "none" ? file.name + " no se puede enviar: " + file.reason + "."
                : file.kind === "reading" ? "Todavía estoy leyendo " + file.name + "."
                : file.kind === "image" && pid !== "gpt" ? "Sin herramientas, Claude no puede abrir imágenes: usa ChatGPT o quita el adjunto."
                : "";
            if (problem) {
                push({role: "assistant", text: problem, error: true, provider: pid});
                return;
            }
        }
        if (!available(pid)) {
            push({
                role: "assistant",
                text: provider(pid).name + " no está disponible (¿instalado?)",
                error: true,
                provider: pid
            });
            return;
        }
        push({
            role: "user",
            text: file ? text + "\n\nAdjunto: " + file.name : text,
            provider: pid
        });
        push({
            role: "assistant",
            text: "",
            provider: pid,
            model: modelLabel(),
            error: false
        });
        busy = true;
        proc.provider = pid;
        // Con la entrada estándar cerrada: si no, codex exec espera leerla.
        // Un mensaje que empiece por "-" no debe tomarse como opción de la CLI.
        let prompt = text.startsWith("-") ? " " + text : text;
        if (file?.kind === "text")
            prompt += "\n\n--- Archivo adjunto: " + file.name + " ---\n" + file.content;
        const command = pid === "gpt" ? codexCommand(prompt) : claudeCommand(prompt);
        // codex: la imagen va como opción, antes del identificador y el mensaje.
        if (file?.kind === "image")
            command.splice(command.indexOf("--json"), 0, "--image=" + file.path);
        FileTray.detach();
        proc.command = [Quickshell.shellDir + "/scripts/nostdin.sh"].concat(command);
        proc.running = true;
    }

    // claude -p: sin herramientas (o solo lectura), sin MCP, sin comandos,
    // sin ajustes de usuario (hooks/plugins de tu Claude Code), streaming.
    function claudeCommand(text: string): var {
        const s = sessions.claude;
        const args = ["claude", "-p", text, "--output-format", "stream-json", "--include-partial-messages", "--verbose", "--strict-mcp-config", "--disable-slash-commands", "--setting-sources", "project", "--tools", Config.ai.tools === "readonly" ? "Read,Glob,Grep" : ""];
        if (Config.ai.claudeModel)
            args.push("--model", Config.ai.claudeModel);
        // Solo valores de la lista conocida (nunca texto libre).
        if (efforts.indexOf(Config.ai.claudeEffort) >= 0)
            args.push("--effort", Config.ai.claudeEffort);
        if (s) {
            args.push("--resume", s);
        } else {
            const id = uuid();
            const ss = Object.assign({}, sessions);
            ss.claude = id;
            sessions = ss;
            args.push("--session-id", id);
        }
        return args;
    }

    // codex exec --json: sandbox de solo lectura (Codex no tiene modo "sin
    // herramientas"), fuera de un repo git, sin pedir aprobaciones.
    // Ojo: `codex exec resume` no acepta --sandbox; la forma -c sandbox_mode=...
    // sirve para los dos (comprobado con codex-cli 0.174). approval_policy
    // "never" evita que se quede esperando una aprobación que nadie puede dar.
    function codexCommand(text: string): var {
        const s = sessions.gpt;
        const args = ["codex", "exec"];
        if (s)
            args.push("resume");
        args.push("--json", "--skip-git-repo-check", "-c", 'sandbox_mode="read-only"', "-c", 'approval_policy="never"');
        if (Config.ai.gptModel)
            args.push("-m", Config.ai.gptModel);
        if (efforts.indexOf(Config.ai.gptEffort) >= 0)
            args.push("-c", "model_reasoning_effort=" + Config.ai.gptEffort);
        // resume: el id de la sesión va justo antes del mensaje.
        if (s)
            args.push(s);
        args.push(text);
        return args;
    }

    // ---------- lectura de la salida (una línea JSON por evento) ----------
    function onLine(pid: string, line: string) {
        let ev;
        try {
            ev = JSON.parse(line);
        } catch (e) {
            return;
        }
        const last = messages[messages.length - 1];
        if (pid === "claude") {
            if (ev.type === "system" && ev.subtype === "init" && ev.model)
                resolvedModel = ev.model;
            else if (ev.type === "stream_event" && ev.event?.type === "content_block_delta" && ev.event.delta?.type === "text_delta")
                updateLast({
                    text: last.text + ev.event.delta.text
                });
            else if (ev.type === "result") {
                if (ev.is_error || ev.subtype !== "success")
                    updateLast({
                        text: last.text || (ev.result || "Error de Claude Code"),
                        error: !last.text
                    });
                else if (!last.text)
                    updateLast({
                        text: ev.result
                    });
                updateLast({
                    model: resolvedModel || last.model
                });
            }
        } else {
            if (ev.type === "thread.started" && ev.thread_id) {
                const ss = Object.assign({}, sessions);
                ss.gpt = ev.thread_id;
                sessions = ss;
            } else if (ev.type === "item.completed" && ev.item?.type === "agent_message") {
                updateLast({
                    text: (last.text ? last.text + "\n\n" : "") + (ev.item.text ?? "")
                });
            } else if (ev.type === "turn.failed" || ev.type === "error") {
                updateLast({
                    text: ev.error?.message ?? ev.message ?? "Error de Codex",
                    error: true
                });
            }
        }
    }

    Process {
        id: proc
        property string provider: ""
        workingDirectory: root.workDir
        // Sin claves de API en el entorno: la CLI usa la sesión de tu plan.
        environment: ({
                ANTHROPIC_API_KEY: null,
                OPENAI_API_KEY: null
            })
        stdout: SplitParser {
            onRead: line => root.onLine(proc.provider, line)
        }
        stderr: StdioCollector {
            id: errOut
        }
        onExited: code => {
            if (!root.busy)
                return;
            root.busy = false;
            const last = root.messages[root.messages.length - 1];
            if (code !== 0 && last && !last.text)
                root.updateLast({
                    text: errOut.text.trim().split("\n").slice(-3).join("\n") || "La CLI terminó con código " + code,
                    error: true
                });
            root.saveHistory();
        }
    }

    // ---------- instalados ----------
    Process {
        running: true
        // `command -v` de cada binario; el script es fijo: `sh -c` es seguro.
        command: ["sh", "-c", "for b in claude codex agy ollama; do command -v $b >/dev/null && echo $b; done; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const b of text.split("\n").filter(x => x))
                    m[b] = true;
                root.installed = m;
            }
        }
    }

    // ---------- historial ----------
    FileView {
        id: hist
        path: root.historyPath
        printErrors: false
        // Lectura bloqueante al arrancar: si fuera asíncrona, podría llegar
        // después de un mensaje nuevo y pisar la conversación en curso.
        blockLoading: true
        onLoaded: {
            // Solo al arrancar: nunca reemplazar una conversación ya empezada.
            if (!Config.ai.history || root.messages.length > 0 || root.busy)
                return;
            try {
                const d = JSON.parse(text());
                root.messages = d.messages || [];
                root.sessions = d.sessions || {};
            } catch (e) {}
        }
    }
    function saveHistory() {
        mkdir.running = true;
    }
    // La carpeta de trabajo debe existir antes del primer mensaje: si no, la
    // CLI no llega a arrancar en una instalación nueva.
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.workDir])
    Process {
        id: mkdir
        command: ["mkdir", "-p", root.workDir]
        onExited: hist.setText(JSON.stringify(Config.ai.history ? {
            messages: root.messages,
            sessions: root.sessions
        } : {
            messages: [],
            sessions: {}
        }))
    }

    IpcHandler {
        target: "chat"
        function send(text: string): string {
            if (root.busy)
                return "ocupado: espera la respuesta anterior";
            root.send(text);
            return root.busy ? "enviado" : "no enviado";
        }
        function provider(id: string): string {
            if (!root.available(id))
                return "no disponible: " + root.enabledIds.filter(x => root.available(x)).join(", ");
            Config.ai.provider = id;
            return "ok";
        }
        function busy(): string {
            return root.busy ? "sí" : "no";
        }
        function reset(): string {
            root.reset();
            return "ok";
        }
        function last(): string {
            const m = root.messages[root.messages.length - 1];
            return m ? JSON.stringify(m) : "";
        }
        function open(): string {
            Panels.open("side:chat", "");
            return "ok";
        }
    }
}
