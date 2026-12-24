pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Translator: traduce la selección (primary) con un modelo local.
// IPC: qs ipc -p ~/proyectos/niri-shell call translate toggle

Singleton {
    id: root

    readonly property bool enabled: Prefs.value("tr.on")
    readonly property string model: Prefs.value("tr.model")
    property bool visible: false
    property bool busy: false
    property string source: ""
    property string out: ""
    property string pinyin: ""
    property string note: ""
    property string error: ""
    property string dir: "auto"
    property string status: ""      // "Copiado", "Guardada en HSK"

    function reset() {
        out = pinyin = note = error = status = "";
    }
    function open() {
        if (!enabled)
            return;
        reset();
        source = "";
        dir = "auto";
        visible = true;
        busy = true;
        selection.running = false;
        selection.running = true;
    }
    // Texto escrito en el lanzador (modo zh), en vez de la selección.
    function translate(text: string) {
        if (!enabled || !text)
            return;
        source = text.slice(0, 2000);
        visible = true;
        run("auto");
    }
    function close() {
        visible = false;
        busy = false;
        worker.running = false;
    }
    function toggle() {
        if (visible)
            close();
        else
            open();
    }
    function run(direction: string) {
        reset();
        dir = direction;
        busy = true;
        worker.running = false;
        worker.running = true;
    }
    function swap() {
        if (source !== "")
            run(dir === "zh-es" ? "es-zh" : "zh-es");
    }
    function copy() {
        if (!out)
            return;
        Quickshell.clipboardText = out;
        status = "Copiado";
    }
    function save() {
        if (!out)
            return;
        const zh = dir === "zh-es" ? source : out;
        const es = dir === "zh-es" ? out : source;
        status = Hsk.add(zh, pinyin, es) ? "Guardada en HSK" : "Ya estaba en HSK";
    }
    onEnabledChanged: if (!enabled) close()

    Process {
        id: selection
        command: ["wl-paste", "--primary", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.source = text.trim().slice(0, 2000);
                if (!root.visible)
                    return;
                if (root.source)
                    root.run("auto");
                else {
                    root.busy = false;
                    root.error = "Selecciona un texto y vuelve a pulsar el atajo";
                }
            }
        }
    }
    Process {
        id: worker
        command: ["python3", Quickshell.shellPath("scripts/translate.py")]
        stdinEnabled: true
        // Una línea de JSON por stdin: el texto no aparece en la lista de procesos.
        onStarted: write(JSON.stringify({text: root.source, model: root.model, dir: root.dir}) + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text)
                    return;
                root.busy = false;
                try {
                    const r = JSON.parse(text);
                    if (!r.ok) {
                        root.error = r.error;
                        return;
                    }
                    root.dir = r.dir;
                    root.out = r.out;
                    root.pinyin = r.pinyin;
                    root.note = r.note;
                } catch (e) {
                    root.error = "Falló la traducción";
                }
            }
        }
    }

    IpcHandler {
        target: "translate"
        function toggle(): void { root.toggle(); }
        function close(): void { root.close(); }
    }
}
