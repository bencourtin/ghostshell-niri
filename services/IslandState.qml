pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// IslandState: qué muestra la isla dinámica del centro.
//
// Estados (tamaños del mockup, ancho × alto, radio):
//   idle    reposo: reproduciendo (360×44) o reloj (280×44)
//   dash    dashboard abierto (560×400)                    <- lo abre el usuario
//   notif   llegó una notificación (380×110), 5 s
//   vol     cambió el volumen (300×44), 1,5 s
//   media   cambió la canción (420×110), 4 s
//   serial  se conectó un puerto serie (380×184), 8 s; con el puntero encima, se queda
//   port    puerto nuevo expuesto a la LAN (380×146), 10 s; ídem
//
// Los estados temporales tienen prioridad: notif > vol > port > serial > media.
// Si llega uno de menor prioridad mientras se muestra otro, se descarta; las
// notificaciones se encolan y se muestran una tras otra.
// Con el dashboard abierto no se interrumpe nada (las notificaciones quedan
// igual en Avisos).
//
// IPC: qs ipc -p ~/proyectos/niri-shell call island dash|close|test <estado>

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property string dashTab: "sum"         // sum | media | perf | dev
    property string perfMetric: "cpu"      // cpu | gpu | vram | ram
    property bool dashOpen: false
    // Bandeja de archivos: no es un panel (su capa a pantalla completa
    // taparía la ventana a la que se quiere arrastrar).
    property bool filesOpen: false
    property string flash: ""          // notif | vol | media | serial | port | fsum | ""
    property string expanded: ""       // tarjeta desplegada: hsk | focus | proj | ""
    onExpandedChanged: Project.pinned = expanded === "proj"
    property var payload: null             // datos del estado temporal

    // Un pedido de permiso de Claude Code tapa los avisos pasajeros; sus otras
    // vistas les ceden el lugar.
    readonly property string state: dashOpen ? "dash" : ClaudeCode.view === "perm" ? "cc" : filesOpen ? "files" : (flash || expanded || (Capture.recording ? "rec" : (ClaudeCode.view ? "cc" : "idle")))

    readonly property var sizes: ({
            idle: Config.verticalBar ? [44, 150, 22] : [400, 44, 22],
            dash: [560, 400, 26],
            notif: [380, 110, 28],
            mixer: [420, 328, 28],
            game: [380, 200, 28],
            vram: [380, 226, 28],
            priv: [380, Privacy.viewHeight, 28],
            updates: [400, Updates.viewHeight, 28],
            vol: [300, 44, 22],
            rec: Config.verticalBar ? [44, 130, 22] : [340, 44, 22],
            media: [420, 110, 30],
            serial: [380, 184, 28],
            port: [380, 146, 28],
            board: [380, DevInfo.monitor ? 262 : 184, 28],
            files: [400, Math.min(348, 138 + FileTray.files.length * 54), 28],
            cc: [440, ClaudeCode.viewHeight, 26],
            hsk: [520, 176, 30],
            focus: [540, 206, 30],
            proj: [560, 214, 30],
            fsum: [380, 72, 28]
        })
    readonly property var size: sizes[state]
    // Reposo con música solo si Ajustes > Barra e islas > Isla central lo permite.
    readonly property bool showsMedia: Media.active !== null && Config.bar.center === "media"

    readonly property var priority: ({
            media: 1,
            serial: 2,
            port: 3,
            vol: 4,
            notif: 5,
            fsum: 6
        })
    readonly property var durations: ({
            notif: 5000,
            vol: 1500,
            media: 4000,
            serial: 8000,
            port: 10000,
            fsum: 10000
        })

    property var queue: []   // notificaciones pendientes

    function openDash(tab: string) {
        if (tab)
            dashTab = tab;
        expanded = "";
        dashOpen = true;
        Panels.open("dash", "");
    }
    function closeDash() {
        dashOpen = false;
        if (Panels.current === "dash")
            Panels.close();
    }

    function show(kind: string, data) {
        if (dashOpen)
            return;
        if (flash && priority[flash] > priority[kind])
            return;
        // vol se refresca sin reiniciar la animación si ya está visible.
        payload = data;
        flash = kind;
        timer.interval = kind === "notif" ? Math.max(1, Config.general.notifSeconds) * 1000 : durations[kind];
        // Avisos "hasta cerrarlos" (notifSeconds = 0): sin temporizador.
        if (kind === "notif" && (Config.general.notifSeconds === 0 || data.urgency === NotificationUrgency.Critical))
            timer.stop();
        else
            timer.restart();
    }
    // Con el puntero sobre el aviso de placa no corre el tiempo.
    function hold(on: bool) {
        if (flash !== "serial" && flash !== "port")
            return;
        if (on)
            timer.stop();
        else
            timer.restart();
    }
    function dismiss() {
        timer.stop();
        next();
    }
    function next() {
        const pending = queue.filter(canShow);
        const waiting = Panels.islandViews.includes(Panels.current);
        queue = waiting ? pending : pending.slice(1);
        flash = "";
        payload = null;
        if (!waiting && pending.length && !dashOpen)
            show("notif", pending[0]);
    }
    function canShow(n): bool {
        return !!n && n.tracked && Notifs.list.includes(n) && (!Notifs.dnd || n.urgency === NotificationUrgency.Critical);
    }
    function reconcile() {
        queue = queue.filter(canShow);
        if (flash === "notif" && !canShow(payload))
            dismiss();
    }


    Timer {
        id: timer
        onTriggered: root.next()
    }

    // Panels cierra el dashboard al hacer clic fuera o con Esc.
    Connections {
        target: Panels
        function onCurrentChanged() {
            if (Panels.current !== "dash" && root.dashOpen)
                root.dashOpen = false;
            // Abierto desde otro lado (p. ej. IPC "panels toggle dash").
            if (Panels.islandViews.includes(Panels.current) && root.flash === "notif") {
                timer.stop();
                root.queue = [root.payload, ...root.queue];
                root.flash = "";
                root.payload = null;
            } else if (Panels.current === "dash") {
                timer.stop();
                root.queue = [];
                root.payload = null;
                root.flash = "";
                root.dashOpen = true;
            } else if (!Panels.islandViews.includes(Panels.current) && root.queue.length && root.flash !== "notif") {
                root.dismiss();
            }
        }
    }

    // ---------- fuentes de eventos ----------
    Connections {
        target: Notifs
        function onDndChanged() { root.reconcile(); }
        function onListChanged() { Qt.callLater(root.reconcile); }
        function onIncoming(n) {
            if (root.dashOpen)
                return;
            if (Panels.islandViews.includes(Panels.current) || (root.flash === "notif" && root.payload !== n)) {
                if (!root.queue.includes(n)) root.queue = root.queue.concat([n]);
                return;
            }
            root.show("notif", n);
        }
    }

    // Volumen: se ignoran los cambios durante el primer segundo (al arrancar
    // PipeWire "cambia" de 0 al valor real).
    property bool _armed: false
    Timer {
        running: true
        interval: 1500
        onTriggered: root._armed = true
    }
    Connections {
        target: Audio
        function onPercentChanged() {
            if (root._armed && !Panels.islandViews.includes(Panels.current))
                root.show("vol", null);
        }
        function onMutedChanged() {
            if (root._armed && !Panels.islandViews.includes(Panels.current))
                root.show("vol", null);
        }
    }

    // Canción nueva en el reproductor activo.
    property string _lastTrack: ""
    readonly property string _track: Media.active ? (Media.active.trackTitle + "|" + Media.active.trackArtist) : ""
    on_TrackChanged: {
        if (_armed && _track !== "" && _track !== _lastTrack)
            show("media", null);
        _lastTrack = _track;
    }

    // Puerto nuevo expuesto a la LAN. Si no se puede mostrar ahora, NetInfo
    // lo vuelve a ofrecer en la siguiente vuelta.
    Connections {
        target: NetInfo
        function onNewPort(port) {
            if (root.dashOpen || Config.general.doNotDisturb || Panels.islandViews.includes(Panels.current))
                return;
            root.show("port", port);
            if (root.flash === "port" && root.payload === port)
                NetInfo.markSeen(port.key);
        }
    }

    // Apagar Electrónica cierra el aviso o el monitor de placa.
    Connections {
        target: Config.electronics
        function onEnabledChanged() {
            if (Config.electronics.enabled)
                return;
            if (root.flash === "serial")
                root.dismiss();
            if (Panels.current === "board")
                Panels.close();
        }
    }

    // Puerto serie conectado.
    Connections {
        target: DevInfo
        function onSerialAdded(dev) {
            root.show("serial", dev);
        }
    }

    IpcHandler {
        target: "island"
        function dash(): string {
            root.dashOpen ? root.closeDash() : root.openDash("");
            return root.state;
        }
        function close(): string {
            root.closeDash();
            root.dismiss();
            return "ok";
        }
        function tab(name: string): string {
            if (["sum", "media", "perf", "dev"].indexOf(name) < 0)
                return "pestaña inválida: sum, media, perf, dev";
            root.openDash(name);
            return "ok";
        }
    }
}
