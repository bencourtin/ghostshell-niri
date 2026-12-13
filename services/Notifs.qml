pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Notifs: servidor de notificaciones (reemplaza a mako/dunst/swaync).
//
// NotificationServer registra org.freedesktop.Notifications en D-Bus: solo un
// programa puede tenerlo a la vez. Si otro daemon ya lo tiene, este no recibe
// nada (y Quickshell lo avisa en el log).
//
//   Notifs.list         todas las notificaciones vivas, la más nueva primero
//   Notifs.groups       agrupadas por app: [{app, icon, items, latest}]
//   Notifs.unread       cuántas llegaron desde la última vez que se abrió Avisos
//   Notifs.dnd          No molestar: se guardan, pero la isla no las anuncia
//                       (las críticas sí)
//   Notifs.incoming(n)  señal para la isla central: "anunciar esta"
//
// IPC: qs ipc -p ~/proyectos/niri-shell call notifs dnd|clear|toggle

Singleton {
    id: root

    readonly property bool dnd: Config.general.doNotDisturb || GameMode.active
    function toggleDnd() { Config.general.doNotDisturb = !Config.general.doNotDisturb; }

    property var arrivals: ({})
    readonly property int unread: list.filter(n => arrivals[n.id]?.unread).length

    readonly property var list: server.trackedNotifications.values.slice().reverse()
        .sort((a, b) => (arrivals[b.id]?.time ?? 0) - (arrivals[a.id]?.time ?? 0))

    // Agrupar por app, conservando el orden (grupo con la más nueva primero).
    readonly property var groups: {
        const map = Object.create(null);
        const order = [];
        for (const n of list) {
            const key = n.appName || "Sistema";
            if (!map[key]) {
                map[key] = {
                    app: key,
                    icon: n.appIcon || n.desktopEntry || "",
                    items: [],
                    latest: arrivals[n.id]?.time ?? Date.now()
                };
                order.push(key);
            }
            map[key].items.push(n);
        }
        return order.map(k => map[k]);
    }

    signal incoming(var notification)

    function receive(n) {
        const id = n.id;
        n.tracked = true;
        if (!arrivals[id]) {
            n.closed.connect(() => {
                const remaining = Object.assign({}, arrivals);
                delete remaining[id];
                arrivals = remaining;
            });
            // Un reemplazo (replaces_id) no crea otra notificación: cambia el
            // texto de esta. Se vuelve a anunciar; callLater junta los cambios.
            const bump = () => root.refresh(n);
            n.summaryChanged.connect(() => Qt.callLater(bump));
            n.bodyChanged.connect(() => Qt.callLater(bump));
        }
        announce(n, n.lastGeneration);
    }
    function refresh(n) {
        if (n && n.tracked)
            announce(n, false);
    }
    function announce(n, restored: bool) {
        const updated = Object.assign({}, arrivals);
        updated[n.id] = {time: Date.now(), unread: !restored && Panels.current !== "side:info"};
        arrivals = updated;
        if (!restored && (!dnd || n.urgency === NotificationUrgency.Critical))
            incoming(n);
    }

    function clear() {
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }
    function dismissGroup(app: string) {
        for (const n of list.filter(x => (x.appName || "Sistema") === app))
            n.dismiss();
    }
    // Clic en una notificación: su acción por defecto si la tiene; luego se descarta.
    function activate(n) {
        const def = n.actions.find(a => a.identifier === "default");
        if (def)
            def.invoke();
        else
            n.dismiss();
    }
    function markRead() {
        if (!unread) return;
        const updated = {};
        for (const [id, entry] of Object.entries(arrivals))
            updated[id] = {time: entry.time, unread: false};
        arrivals = updated;
    }

    // "hace 3 min", "ahora", "14:32"
    function ago(ms: real): string {
        const s = (Date.now() - ms) / 1000;
        if (s < 60)
            return "ahora";
        if (s < 3600)
            return Math.floor(s / 60) + " min";
        if (s < 86400)
            return Qt.formatTime(new Date(ms), "HH:mm");
        return Qt.formatDate(new Date(ms), "d/M");
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => root.receive(n)
    }

    IpcHandler {
        target: "notifs"
        function dnd(): string {
            root.toggleDnd();
            return root.dnd ? "no molestar: sí" : "no molestar: no";
        }
        function clear(): string {
            root.clear();
            return "ok";
        }
        function toggle(): string {
            Panels.toggle("side:info", "");
            return Panels.current || "cerrado";
        }
        function count(): string {
            return String(root.list.length);
        }
    }
}
