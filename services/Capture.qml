pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Capture: capturas, lectura de texto (OCR) y grabación de pantalla.
// La selección se hace en panels/ShotLayer.qml; aquí se ejecuta.
//
// grim hace las capturas. tesseract (OCR) y gpu-screen-recorder (grabar) son
// opcionales: si faltan, su botón queda deshabilitado.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool hasOcr: false
    property bool hasRecorder: false

    property bool hidden: false      // la capa se oculta para no salir en la foto
    property bool reading: false
    property string text: ""         // resultado del OCR
    property bool textReady: false

    readonly property bool recording: recorder.running
    property int seconds: 0
    property string recordKind: ""   // "región" | "pantalla"
    property string recordPath: ""

    property var pending: null       // lo que se hará cuando la capa ya no se vea
    readonly property var script: ["/usr/bin/python3", "-I", Quickshell.shellPath("scripts/capture.py")]

    function detect() { which.running = true; }
    function reset() {
        hidden = false;
        reading = false;
        textReady = false;
        text = "";
    }
    // Da tiempo a que el compositor redibuje sin la capa.
    function later(action: var) {
        pending = action;
        delay.restart();
    }
    Timer {
        id: delay
        interval: 250
        onTriggered: {
            const action = root.pending;
            root.pending = null;
            if (action)
                action();
        }
    }

    function shotRegion(geometry: string) { finish(["shot", "region", geometry]); }
    function shotOutput(name: string) { finish(["shot", "output", name]); }
    function finish(args: var) {
        Panels.close();
        // Separado del shell: el aviso espera un clic y debe sobrevivir a recargas.
        later(() => Quickshell.execDetached(root.script.concat(args)));
    }
    function shotWindow() {
        Panels.close();
        later(() => Niri.action("screenshot-window"));
    }

    function readText(geometry: string) {
        if (!hasOcr || reader.running)
            return;
        hidden = true;
        reading = true;
        textReady = false;
        later(() => {
            reader.command = root.script.concat(["ocr", geometry]);
            reader.running = true;
        });
    }
    Process {
        id: reader
        stdout: StdioCollector { id: readerOut }
        onExited: code => {
            if (!root.reading)
                return; // se canceló
            root.text = code === 0 ? readerOut.text : "";
            root.reading = false;
            root.textReady = true;
            root.hidden = false;
        }
    }
    // Ya capturada la zona, la capa puede volver mientras tesseract trabaja.
    Timer {
        running: root.reading && !delay.running
        interval: 600
        onTriggered: root.hidden = false
    }

    // target: nombre del monitor, o "" con geometry "WxH+X+Y".
    function record(target: string, geometry: string) {
        if (!hasRecorder || recording)
            return;
        Panels.close();
        later(() => {
            const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss");
            root.recordPath = Quickshell.env("HOME") + "/Videos/Recordings/Grabación " + stamp + ".mp4";
            root.recordKind = target ? "pantalla" : "región";
            const where = target ? ["-w", target] : ["-w", "region", "-region", geometry];
            // pdeathsig: si el shell muere, la grabación se cierra y se guarda.
            recorder.command = ["setpriv", "--pdeathsig", "INT", "gpu-screen-recorder"]
                .concat(where, ["-f", "60", "-a", "default_output", "-o", root.recordPath]);
            root.seconds = 0;
            mkdir.running = true;
        });
    }
    // SIGINT: guarda y termina.
    function stop() {
        if (recording)
            recorder.signal(2);
    }
    Process {
        id: mkdir
        command: ["mkdir", "-p", Quickshell.env("HOME") + "/Videos/Recordings"]
        onExited: recorder.running = true
    }
    Process {
        id: recorder
        stderr: StdioCollector { id: recorderErr }
        onExited: code => {
            if (code === 0)
                Quickshell.execDetached(root.script.concat(["saved", root.recordPath]));
            else
                Quickshell.execDetached(["notify-send", "-a", "Captura", "La grabación falló",
                    recorderErr.text.trim().split("\n").pop().slice(0, 200)]);
        }
    }
    Timer {
        running: root.recording
        repeat: true
        interval: 1000
        onTriggered: root.seconds++
    }

    Process {
        id: which
        command: ["which", "tesseract", "gpu-screen-recorder"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.hasOcr = /\/tesseract$/m.test(text);
                root.hasRecorder = /\/gpu-screen-recorder$/m.test(text);
            }
        }
    }

    IpcHandler {
        target: "capture"
        function stop(): string {
            if (!root.recording)
                return "no se está grabando";
            root.stop();
            return "ok";
        }
    }
}
