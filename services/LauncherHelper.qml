pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// LauncherHelper: el proceso scripts/launcher.py, para lo que tarda (archivos,
// diccionario, proyectos, procesos). Arranca con la primera orden y se cierra
// con el lanzador: oculto no gasta nada.
//
//   LauncherHelper.ask({op: "files", ...})   la respuesta llega por reply(m)

Singleton {
    id: root
    signal reply(var m)
    property var pending: []

    function ask(m: var) {
        if (worker.running && worker.up) {
            worker.write(JSON.stringify(m) + "\n");
            return;
        }
        pending = pending.concat([m]);
        worker.running = true;
    }
    function stop() {
        pending = [];
        worker.running = false;
    }

    Process {
        id: worker
        property bool up: false
        stdinEnabled: true
        command: ["setpriv", "--pdeathsig", "TERM", "/usr/bin/python3", "-I", Quickshell.shellPath("scripts/launcher.py")]
        onStarted: {
            up = true;
            const list = root.pending;
            root.pending = [];
            for (const m of list)
                write(JSON.stringify(m) + "\n");
        }
        onExited: {
            up = false;
            // Se pidió algo mientras se cerraba: arrancar otra vez.
            if (root.pending.length)
                Qt.callLater(() => worker.running = true);
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.reply(JSON.parse(line));
                } catch (e) {
                    console.warn("LauncherHelper:", e);
                }
            }
        }
    }
}
