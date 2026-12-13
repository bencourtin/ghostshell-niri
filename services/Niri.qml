pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Niri: estado del compositor (escritorios y ventanas) para todo el shell.
//
// Quickshell no trae un módulo para niri, así que escuchamos su IPC directo:
// `niri msg --json event-stream` imprime un objeto JSON por línea. Al conectarse
// manda el estado completo (WorkspacesChanged, WindowsChanged, ...) y después
// solo los cambios. Aquí guardamos una copia y exponemos:
//
//   Niri.workspaces             escritorios, ordenados por monitor e índice
//   Niri.windows                id -> ventana (objeto tal cual lo da niri)
//   Niri.focusedWindowId        id de la ventana con foco, o -1
//   Niri.layoutName             distribución de teclado activa
//   Niri.windowsOn(output)      ventanas del escritorio visible de un monitor,
//                               en el orden del layout (columna, fila)
//   Niri.focusWindow(id)        enfocar una ventana
//   Niri.action(...)            cualquier `niri msg action ...`
//
// Eventos y campos: https://niri-wm.github.io/niri/niri_ipc/enum.Event.html
// (comprobados con niri 26.04: cada ventana trae layout.pos_in_scrolling_layout).

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // ---------- estado público ----------
    property var workspaces: []
    property var windows: ({})
    property int focusedWindowId: -1
    readonly property var focusedWindow: windows[focusedWindowId] ?? null
    property bool overviewOpen: false
    // Transmisiones de pantalla en curso (Privacy.qml).
    property var casts: []

    // Distribuciones de teclado (input > xkb en la config de niri).
    property var layoutNames: []
    property int layoutIdx: 0
    readonly property string layoutName: layoutNames[layoutIdx] ?? ""

    // ---------- consultas ----------
    // Escritorio visible (activo) de un monitor.
    function activeWorkspaceOn(output: string): var {
        return workspaces.find(w => w.output === output && w.is_active) ?? null;
    }

    // Ventanas del escritorio visible de `output`, ordenadas como se ven:
    // primero las del layout de columnas (por columna y luego fila), después
    // las flotantes (no tienen posición en columnas), por id para que el
    // orden no salte.
    function windowsOn(output: string): var {
        const ws = activeWorkspaceOn(output);
        if (!ws)
            return [];
        const list = Object.values(windows).filter(w => w.workspace_id === ws.id);
        const key = w => w.layout?.pos_in_scrolling_layout ?? null;
        return list.sort((a, b) => {
            const pa = key(a), pb = key(b);
            if (pa && pb)
                return pa[0] - pb[0] || pa[1] - pb[1];
            if (pa)
                return -1;
            if (pb)
                return 1;
            return a.id - b.id;
        });
    }

    // ---------- acciones ----------
    function action(...args) {
        // Arreglo de argumentos: nada pasa por un shell.
        Quickshell.execDetached(["niri", "msg", "action", ...args.map(String)]);
    }
    function focusWindow(id: int) {
        action("focus-window", "--id", id);
    }

    // ---------- lectura del event-stream ----------
    Process {
        id: stream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        // SplitParser corta stdout por líneas: cada línea es un evento.
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.handle(JSON.parse(line));
                } catch (e) {
                    console.warn("Niri: evento no parseable:", line);
                }
            }
        }
        // Si niri se reinicia o el proceso muere, reconectar al segundo.
        onExited: reconnect.start()
    }

    Timer {
        id: reconnect
        interval: 1000
        onTriggered: stream.running = true
    }

    // QML solo nota un cambio si se reasigna la propiedad: por eso cada caso
    // construye una lista u objeto nuevo en vez de mutar el existente.
    function handle(ev) {
        const [name, d] = Object.entries(ev)[0];
        switch (name) {
        case "CastsChanged":
            casts = d.casts;
            break;
        case "CastStartedOrChanged":
            casts = casts.filter(c => c.stream_id !== d.cast.stream_id).concat([d.cast]);
            break;
        case "CastStopped":
            casts = casts.filter(c => c.stream_id !== d.stream_id);
            break;
        case "WorkspacesChanged":
            workspaces = d.workspaces.slice().sort((a, b) => a.output === b.output ? a.idx - b.idx : (a.output < b.output ? -1 : 1));
            break;
        case "WorkspaceActivated":
            {
                const target = workspaces.find(w => w.id === d.id);
                if (!target)
                    break;
                workspaces = workspaces.map(w => Object.assign({}, w, {
                    is_active: w.output === target.output ? w.id === d.id : w.is_active,
                    is_focused: d.focused ? w.id === d.id : w.is_focused
                }));
                break;
            }
        case "WorkspaceActiveWindowChanged":
            workspaces = workspaces.map(w => w.id === d.workspace_id ? Object.assign({}, w, {
                active_window_id: d.active_window_id
            }) : w);
            break;
        case "WindowsChanged":
            {
                const map = {};
                let focused = -1;
                for (const w of d.windows) {
                    map[w.id] = w;
                    if (w.is_focused)
                        focused = w.id;
                }
                windows = map;
                focusedWindowId = focused;
                break;
            }
        case "WindowOpenedOrChanged":
            {
                const map = Object.assign({}, windows);
                map[d.window.id] = d.window;
                windows = map;
                if (d.window.is_focused)
                    focusedWindowId = d.window.id;
                break;
            }
        case "WindowClosed":
            {
                const map = Object.assign({}, windows);
                delete map[d.id];
                windows = map;
                if (focusedWindowId === d.id)
                    focusedWindowId = -1;
                break;
            }
        case "WindowFocusChanged":
            focusedWindowId = d.id ?? -1;
            break;
        case "WindowLayoutsChanged":
            {
                // Llega al mover ventanas entre columnas: [[id, layout], ...].
                const map = Object.assign({}, windows);
                for (const [id, layout] of d.changes)
                    if (map[id])
                        map[id] = Object.assign({}, map[id], {
                            layout
                        });
                windows = map;
                break;
            }
        case "KeyboardLayoutsChanged":
            layoutNames = d.keyboard_layouts.names;
            layoutIdx = d.keyboard_layouts.current_idx;
            break;
        case "KeyboardLayoutSwitched":
            layoutIdx = d.idx;
            break;
        case "OverviewOpenedOrClosed":
            overviewOpen = d.is_open;
            break;
        }
    }
}
