pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Toasts: qué tarjetas de aviso hay en pantalla y con qué nivel.
//
// Notifs sigue siendo el dueño de las notificaciones; aquí solo se decide
// cuáles se ven. Cerrar una tarjeta NO descarta la notificación: queda en
// Avisos. El tiempo de cada tarjeta lo lleva components/Toast.qml.
//
// Niveles (color + icono + etiqueta):
//   crit  urgencia crítica                      no se cierra sola
//   warn  categoría *.error                     9 s
//   msg   apps de mensajería o categoría im/email  6 s
//   ok    categoría *.complete                  4 s
//   info  todo lo demás                         6 s
// Se puede forzar con el hint x-niri-level (info|msg|ok|warn):
//   notify-send -h string:x-niri-level:warn "GPU" "83 °C"
// Ajustes > Notificaciones > Duración escala esos tiempos (5 s = los de arriba).

Singleton {
    id: root

    // Más nueva primero. Cada entrada: {key, n, level}. `model` solo lleva las
    // claves para que el Repeater no recree (y reinicie) las demás tarjetas.
    readonly property ListModel model: ListModel {}
    property var entries: ({})
    readonly property int count: model.count
    property int held: 0            // retenidas por No molestar

    readonly property var levels: ({
            info: {tag: "INFO", icon: "info", secs: 6, rank: 0},
            ok: {tag: "LISTO", icon: "check", secs: 4, rank: 1},
            msg: {tag: "MENSAJE", icon: "chat", secs: 6, rank: 2},
            warn: {tag: "ATENCIÓN", icon: "warning", secs: 9, rank: 3},
            crit: {tag: "CRÍTICO", icon: "warning", secs: 0, rank: 4}
        })
    function colorOf(level: string): color {
        return {msg: "#60a5fa", ok: "#4ade80", warn: "#fbbf24", crit: "#fb7185"}[level] ?? Theme.accent;
    }

    // Nivel más grave en pantalla y el título más reciente (para la isla).
    property string worst: "info"
    property string latest: ""

    function classify(n): string {
        if (n.urgency === NotificationUrgency.Critical)
            return "crit";
        const forced = String(n.hints["x-niri-level"] ?? "");
        if (["info", "msg", "ok", "warn"].includes(forced))
            return forced;
        const category = String(n.hints["category"] ?? "");
        const app = (n.appName || "") + " " + (n.desktopEntry || "");
        if (/^(im|email)(\.|$)/.test(category) || /whatsapp|discord|vesktop|telegram|wechat|weixin|instagram|signal|slack/i.test(app))
            return "msg";
        if (category.endsWith(".complete"))
            return "ok";
        if (category.endsWith(".error"))
            return "warn";
        return "info";
    }

    function indexOfKey(key: int): int {
        for (let i = 0; i < model.count; i++)
            if (model.get(i).key === key)
                return i;
        return -1;
    }
    function summarize() {
        let top = "info";
        for (let i = 0; i < model.count; i++) {
            const level = entries[model.get(i).key].level;
            if (levels[level].rank > levels[top].rank)
                top = level;
        }
        worst = top;
        latest = model.count ? (entries[model.get(0).key].n?.summary ?? "") : "";
    }

    function push(n) {
        const key = n.id;
        const entry = {n: n, level: classify(n)};
        const known = indexOfKey(key);
        if (known >= 0)
            remove(key);
        entries[key] = entry;
        model.insert(0, {key: key});
        // Las que no caben salen de la pantalla (siguen en Avisos). Las
        // críticas solo ceden su sitio a otra crítica.
        while (model.count > Math.max(1, Prefs.value("nt.max"))) {
            let victim = model.count - 1;
            while (victim > 0 && entries[model.get(victim).key].level === "crit")
                victim--;
            if (victim === 0)
                victim = model.count - 1;
            remove(model.get(victim).key);
        }
        summarize();
    }
    function remove(key: int) {
        const i = indexOfKey(key);
        if (i < 0)
            return;
        model.remove(i);
        delete entries[key];
        summarize();
    }
    function clear() {
        model.clear();
        entries = {};
        summarize();
    }
    // Se acabó el tiempo: las "transient" no deben quedar en Avisos.
    function expire(key: int) {
        const n = entries[key]?.n;
        remove(key);
        if (n && n.transient)
            n.expire();
    }

    Connections {
        target: Notifs
        function onIncoming(n) {
            root.push(n);
        }
        function onRetained() {
            root.held += 1;
        }
        function onDndChanged() {
            if (!Notifs.dnd) {
                root.held = 0;
                return;
            }
            for (let i = root.model.count - 1; i >= 0; i--) {
                const key = root.model.get(i).key;
                if (root.entries[key].level !== "crit")
                    root.remove(key);
            }
        }
        // Descartada desde Avisos, por la app, etc.
        function onListChanged() {
            Qt.callLater(() => {
                for (let i = root.model.count - 1; i >= 0; i--) {
                    const key = root.model.get(i).key;
                    if (!Notifs.list.includes(root.entries[key].n))
                        root.remove(key);
                }
            });
        }
    }
}
