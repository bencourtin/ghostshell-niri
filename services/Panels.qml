pragma Singleton
// ^ Primera línea a propósito (ver la nota en Config.qml).

// Panels: qué panel flotante está abierto (uno a la vez).
//
//   Panels.current   "" | "control" | "power"
//   Panels.output    monitor donde se muestra
//   Panels.toggle(name, output)  abrir/cerrar; si había otro abierto, lo reemplaza
//   Panels.close()
//
// IPC (útil para atajos de niri):
//   qs ipc -p ~/proyectos/niri-shell call panels toggle control
//   qs ipc -p ~/proyectos/niri-shell call panels toggle power
//   qs ipc -p ~/proyectos/niri-shell call panels close

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var names: ["control", "power"]
    property string current: ""
    property string output: ""

    function toggle(name: string, out: string) {
        if (current === name) {
            close();
            return;
        }
        // Sin monitor explícito (p. ej. desde IPC): el del escritorio con foco.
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
}
