pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// NetInfo: datos de Ajustes > Red y puertos y aviso de puerto nuevo.
// Todo lo lee bin/net (scripts/net.rs); aquí solo se guarda y se decide cuándo
// pedirlo. Con la página cerrada y el aviso apagado no se ejecuta nada.
//
//   * Con la página abierta (`watching`) se refresca la pestaña visible.
//   * Con Config.net.portAlert (apagado por defecto) se miran los puertos cada 5 s y se emite
//     newPort una vez por cada puerto nuevo expuesto a la LAN.
//   * Cerrar pide dos clics: requestClose().
//   * Escanear la LAN solo ocurre al llamar scan(), nunca solo.

Singleton {
    id: root

    property bool watching: false
    property int tab: 0                  // 0 puertos · 1 conexiones · 2 dispositivos
    property int filter: 0               // 0 todos · 1 LAN · 2 local

    property var ports: []
    property var conns: []
    property var adapters: []
    property var radios: ({wifi: {present: false, on: false}, bluetooth: {present: false, on: false}})
    property var neighbors: []
    property string lanIp: ""
    property string link: ""             // ethernet | wifi
    property real latency: -1

    property string asking: ""           // clave del puerto que espera el segundo clic
    property string message: ""          // resultado del último cierre
    property string copied: ""
    readonly property bool scanning: scanner.running
    property bool scanned: false

    signal newPort(var port)

    function command(args: var): var {
        return ["setpriv", "--pdeathsig", "TERM", Quickshell.shellPath("bin/net"), ...args];
    }

    // bin/net se compila la primera vez que hace falta (y si cambia net.rs).
    property bool built: false
    readonly property bool needed: watching || Config.net.portAlert
    onNeededChanged: if (needed && !built)
        builder.running = true
    Process {
        id: builder
        command: [Quickshell.shellPath("scripts/build-net.sh")]
        onExited: code => {
            root.built = code === 0;
            root.message = root.built ? "" : "No se pudo compilar scripts/net.rs: falta rust (rustc)";
            root.poll();
        }
    }
    function parse(text: string): var {
        try {
            return JSON.parse(text);
        } catch (e) {
            return null;
        }
    }

    function poll() {
        // Mientras se pide confirmación la lista no se mueve bajo el puntero.
        if (!built || !watching || asking !== "")
            return;
        const job = [portsJob, connsJob, devicesJob][tab];
        // La cabecera (IP, latencia, expuestos) sale de la lista de puertos.
        if (!portsJob.running)
            portsJob.running = true;
        if (!job.running)
            job.running = true;
    }
    onWatchingChanged: {
        asking = "";
        message = "";
        copied = "";
        poll();
    }
    onTabChanged: {
        asking = "";
        poll();
    }
    Timer {
        running: root.watching
        interval: 4000
        repeat: true
        onTriggered: root.poll()
    }

    Process {
        id: portsJob
        command: root.command(["ports"])
        stdout: StdioCollector {
            onStreamFinished: {
                const data = root.parse(text);
                if (!data || root.asking !== "")
                    return;
                root.ports = data.ports;
                root.lanIp = data.ip;
                root.link = data.link;
                root.latency = data.latency;
            }
        }
    }
    Process {
        id: connsJob
        command: root.command(["conns"])
        stdout: StdioCollector {
            onStreamFinished: root.conns = root.parse(text)?.conns ?? root.conns
        }
    }
    Process {
        id: devicesJob
        command: root.command(["devices"])
        stdout: StdioCollector {
            onStreamFinished: root.takeDevices(root.parse(text))
        }
    }
    function takeDevices(data: var) {
        if (!data)
            return;
        adapters = data.adapters;
        radios = data.radios;
        neighbors = data.neighbors;
    }

    // ---------- escanear ----------
    function scan() {
        if (!scanner.running)
            scanner.running = true;
    }
    Process {
        id: scanner
        command: root.command(["devices", "--scan"])
        stdout: StdioCollector {
            onStreamFinished: {
                root.takeDevices(root.parse(text));
                root.scanned = true;
            }
        }
    }

    // ---------- cerrar ----------
    function closable(port: var): bool {
        return !!port && ["own", "user-unit", "system-unit", "docker"].includes(port.kind);
    }
    // Primer clic: pedir confirmación; segundo (antes de 4 s): cerrar.
    function requestClose(port: var) {
        if (!closable(port) || closer.running)
            return;
        if (asking !== port.key) {
            asking = port.key;
            forget.restart();
            return;
        }
        asking = "";
        message = "";
        closer.command = command(["close", port.key, String(port.pid), port.target]);
        closer.running = true;
    }
    Timer {
        id: forget
        interval: 4000
        onTriggered: root.asking = ""
    }
    Process {
        id: closer
        stdout: StdioCollector {
            onStreamFinished: {
                root.message = root.parse(text)?.message ?? "No se pudo cerrar";
                again.restart();
            }
        }
    }
    Timer {
        id: again
        interval: 800
        onTriggered: root.poll()
    }

    function copy(id: string, text: string) {
        Quickshell.clipboardText = text;
        copied = id;
    }

    function setRadio(which: string, on: bool) {
        Quickshell.execDetached(which === "wifi" ? ["nmcli", "radio", "wifi", on ? "on" : "off"] : ["bluetoothctl", "power", on ? "on" : "off"]);
        again.restart();
    }

    // ---------- aviso de puerto nuevo ----------
    property var seen: ({})
    property bool baseline: false
    // UDP con puerto alto son casi siempre clientes (Firefox, Discord), no
    // servicios: avisar de ellos sería ruido constante.
    // La misma regla vale para el contador de la cabecera.
    function announces(port: var): bool {
        return port.lan && !temporary(port);
    }
    function temporary(port: var): bool {
        return port.proto === "udp" && port.port >= 32768;
    }
    // Quien escucha marca la clave con markSeen() si llegó a mostrar el aviso;
    // si no (dashboard abierto, no molestar), se reintenta en la próxima vuelta.
    function markSeen(key: string) {
        seen[key] = true;
    }
    Timer {
        running: root.built && Config.net.portAlert
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onRunningChanged: if (!running) {
            root.seen = ({});
            root.baseline = false;
        }
        onTriggered: if (!watcher.running)
            watcher.running = true
    }
    Process {
        id: watcher
        command: root.command(["ports", "--quick"])
        stdout: StdioCollector {
            onStreamFinished: {
                const data = root.parse(text);
                if (!data || !Config.net.portAlert)
                    return;
                const exposed = data.ports.filter(root.announces);
                // Lo que ya escuchaba al arrancar no se anuncia.
                if (!root.baseline) {
                    for (const p of exposed)
                        root.markSeen(p.key);
                    root.baseline = true;
                    return;
                }
                const fresh = exposed.find(p => !root.seen[p.key]);
                if (fresh)
                    root.newPort(fresh);
            }
        }
    }
}
