pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Project: estado del repo de la terminal o editor con foco (solo lectura).

Singleton {
    id: root

    readonly property bool enabled: Prefs.value("pj.on")
    readonly property var hidden: Config.prefs["pj.hidden"] ?? []
    readonly property string editor: Prefs.value("pj.ed")
    property var info: null
    property var services: []       // [{name, active}]
    property bool pinned: false     // con la tarjeta abierta no cambia

    readonly property var window: Niri.focusedWindow
    readonly property bool dev: /kitty|alacritty|foot|ghostty|wezterm|konsole|code|codium|zed/i.test(window?.app_id ?? "")
    readonly property int pid: enabled && dev ? (window.pid ?? 0) : 0

    onPidChanged: refresh()
    onHiddenChanged: refresh()
    function refresh() {
        if (pinned)
            return;
        if (pid <= 0) {
            info = null;
            return;
        }
        probe.running = false;
        probe.command = ["python3", Quickshell.shellPath("scripts/project.py"), "status", String(pid)].concat(hidden);
        probe.running = true;
    }
    function checkServices() {
        if (!units.running)
            units.running = true;
    }
    function open() {
        if (!info)
            return;
        // Argumentos aparte: la ruta nunca se interpreta. zed vive en ~/.local/bin.
        Quickshell.execDetached(["sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec \"$0\" \"$1\"", editor === "zed" ? "zed" : "code-oss", info.path]);
    }
    function hide() {
        if (!info)
            return;
        Config.prefs = Object.assign({}, Config.prefs, {"pj.hidden": hidden.concat([info.path])});
        pinned = false;
        info = null;
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.pid > 0
        onTriggered: root.refresh()
    }
    Process {
        id: probe
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.info = JSON.parse(text);
                } catch (e) {}
            }
        }
    }
    // is-active solo pregunta: no arranca nada.
    Process {
        id: units
        command: ["sh", "-c", "for u in ollama docker postgresql; do echo \"$u $(systemctl is-active $u.service)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: root.services = text.trim().split("\n").map(l => ({name: l.split(" ")[0], active: l.split(" ")[1] === "active"}))
        }
    }
}
