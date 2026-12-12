pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// PipeWire expone el nodo de salida. PipeWire-Pulse añade los puertos
// físicos que comparten ese nodo (p. ej., parlantes y jack frontal).
Singleton {
    id: root
    property var bySink: ({})
    property bool pending: false

    function refresh() {
        if (snapshot.running) pending = true;
        else snapshot.running = true;
    }

    Process {
        id: snapshot
        command: ["pactl", "--format=json", "list", "sinks"]
        environment: ({LC_ALL: "C"})
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                try {
                    for (const sink of JSON.parse(text)) {
                        const active = sink.active_port?.name ?? sink.active_port ?? "";
                        next[sink.name] = {
                            active, ports: (sink.ports || []).filter(p => p.availability !== "not available" && p.availability !== "no"),
                            form: sink.properties?.["device.form_factor"] || ""
                        };
                    }
                } catch (error) { /* El servidor puede desaparecer durante la lectura. */ }
                root.bySink = next;
            }
        }
        onExited: if (root.pending) {
            root.pending = false;
            debounce.restart();
        }
    }
    Timer { id: debounce; interval: 120; onTriggered: root.refresh() }
    Timer { id: retry; interval: 5000; onTriggered: if (Audio.sink) events.running = true }
    Process {
        id: events
        command: ["pactl", "subscribe"]
        environment: ({LC_ALL: "C"})
        stdout: SplitParser {
            onRead: line => {
                if (/ on (sink|card|server) #/.test(line))
                    debounce.restart();
            }
        }
        onStarted: root.refresh()
        onExited: if (Audio.sink) retry.restart()
    }
    function sync() {
        events.running = !!Audio.sink;
        if (Audio.sink) debounce.restart();
        else bySink = {};
    }
    Component.onCompleted: sync()
    Connections { target: Audio; function onSinkChanged() { root.sync(); } }
}
