pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Panels: qué panel flotante está abierto (uno a la vez).
//
//   Panels.current   "" | "control" | "power" | "dash" | "side:info" |
//                    "side:apps" | "side:clima" | "walls" | "keys" (chuleta)
//   Panels.output    monitor donde se muestra
//   Panels.toggle(name, output)  abrir/cerrar; si había otro abierto, lo reemplaza
//   Panels.open(name, output)    abrir (sin alternar)
//   Panels.close()
//
// IPC (útil para atajos de niri):
//   qs ipc -p ~/proyectos/niri-shell call panels toggle control
//   qs ipc -p ~/proyectos/niri-shell call panels toggle power
//   qs ipc -p ~/proyectos/niri-shell call panels toggle side:clima
//   qs ipc -p ~/proyectos/niri-shell call panels close

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var names: ["board", "priv", "shot", "clip", "updates", "keys", "walls", "games", "game", "vram", "mixer", "launcher", "control", "power", "dash", "side:info", "side:apps", "side:clima", "side:chat", "settings"]
    // Lado del panel abierto: "right" (tarjetas), "side" (panel lateral) o "dash".
    readonly property string kind: current.startsWith("side:") ? "side" : (islandViews.includes(current) || current === "dash" || current === "settings" || current === "launcher" || current === "walls" || current === "keys" || current === "clip" || current === "shot" ? current : (current ? "right" : ""))
    readonly property string sideTab: current.startsWith("side:") ? current.slice(5) : ""
    // Vistas que abren dentro de la isla central.
    readonly property var islandViews: ["mixer", "game", "vram", "updates", "priv", "board"]
    property string current: ""
    property string output: ""
    // Sección abierta en Ajustes (se recuerda entre aperturas).
    property string settingsSection: "home"

    function toggle(name: string, out: string) {
        if (name === "board" && !Config.electronics.enabled)
            return;
        if (current === name) {
            close();
            return;
        }
        // Sin monitor explícito (p. ej. desde IPC): el del escritorio con foco.
        output = out || (Niri.workspaces.find(w => w.is_focused)?.output ?? "");
        current = name;
    }
    function open(name: string, out: string) {
        if (name === "board" && !Config.electronics.enabled)
            return;
        output = out || (Niri.workspaces.find(w => w.is_focused)?.output ?? "");
        current = name;
    }
    function close() {
        current = "";
    }

    IpcHandler {
        target: "panels"
        function toggle(name: string): string {
            if (root.names.indexOf(name) < 0)
                return "panel desconocido: " + root.names.join(", ");
            root.toggle(name, "");
            return root.current || "cerrado";
        }
        function close(): string {
            root.close();
            return "ok";
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle("launcher", ""); }
        function open(): void { root.open("launcher", ""); }
        function close(): void { if (root.current === "launcher") root.close(); }
    }

    // qs ipc -p ~/proyectos/niri-shell call settings open theme
    IpcHandler {
        target: "settings"
        function open(section: string): string {
            const ok = ["home", "general", "wall", "theme", "store", "env", "net", "bar", "ai", "screen", "adv"];
            if (ok.indexOf(section) < 0)
                return "sección desconocida: " + ok.join(", ");
            root.settingsSection = section;
            root.open("settings", "");
            return "ok";
        }
    }
}
