pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Display: escala de las pantallas (Ajustes > Pantalla y audio > Escala).
//
// `niri msg output <nombre> scale <x>` cambia la escala en caliente, SIN tocar
// ~/.config/niri/config.kdl: dura hasta que niri se reinicie o recargue la
// config. Por eso la interfaz lo dice ("hasta reiniciar niri").

Singleton {
    id: root

    property var outputs: []   // [{name, scale}]
    readonly property var steps: [1, 1.25, 1.5]

    function refresh() {
        query.running = true;
    }
    function cycleScale(name: string) {
        const o = outputs.find(x => x.name === name);
        if (!o)
            return;
        const i = steps.findIndex(s => Math.abs(s - o.scale) < 0.01);
        const next = steps[(i + 1) % steps.length];
        Quickshell.execDetached(["niri", "msg", "output", name, "scale", String(next)]);
        later.restart();
    }

    Process {
        id: query
        command: ["niri", "msg", "--json", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.outputs = Object.keys(d).map(k => ({
                                name: k,
                                scale: d[k].logical?.scale ?? 1
                            }));
                } catch (e) {}
            }
        }
    }
    Timer {
        id: later
        interval: 500
        onTriggered: root.refresh()
    }
    Component.onCompleted: refresh()
}
