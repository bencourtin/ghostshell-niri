pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Apps: apps instaladas (archivos .desktop) para la pestaña Apps.
//
// DesktopEntries.applications ya trae todas las entradas visibles. Aquí se
// ordenan por uso (cuántas veces se abrieron desde el shell) y se filtran:
// coincide si el texto buscado está al inicio de alguna palabra del nombre,
// del nombre genérico o de las palabras clave.
//
//   Apps.search(texto)  lista ordenada
//   Apps.launch(entry)  abrir y contar el uso (~/.local/state/niri-shell/apps.json)

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values.filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))

    function search(q: string): var {
        q = q.trim().toLowerCase();
        const uses = usage.counts ?? {};
        let list = all;
        if (q !== "") {
            const starts = s => (s || "").toLowerCase().split(/[\s\-_.]+/).some(w => w.startsWith(q));
            list = all.filter(e => starts(e.name) || starts(e.genericName) || (e.keywords || []).some(k => k.toLowerCase().startsWith(q)) || e.name.toLowerCase().includes(q));
        }
        // Desempate por nombre: el sort de QML no es estable.
        return list.slice().sort((a, b) => ((uses[b.id] ?? 0) - (uses[a.id] ?? 0)) || a.name.localeCompare(b.name));
    }

    function launch(e) {
        const c = Object.assign({}, usage.counts ?? {});
        c[e.id] = (c[e.id] ?? 0) + 1;
        usage.counts = c;
        e.execute();
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/niri-shell/apps.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: usage
            property var counts: ({})
        }
    }
}
