pragma Singleton
import QtQuick
import Quickshell
import qs.components

// History: historial de notificaciones en disco (notifications.json).
// Límite por cantidad y por días; de las apps excluidas no se guarda el cuerpo.
// Nada se sincroniza.

Singleton {
    id: root

    readonly property bool enabled: Prefs.value("nh.on")
    readonly property int maxItems: Prefs.value("nh.max")
    readonly property int maxDays: Prefs.value("nh.days")
    readonly property var excluded: Config.prefs["nh.excl"] ?? []
    property var items: []            // la más nueva primero
    property string filter: "all"     // all | held | app:<nombre>
    property var _early: []           // llegadas antes de leer el archivo
    property var _uids: ({})          // id vivo -> uid guardado (reemplazos)

    function prune(list: var): var {
        const oldest = Date.now() - maxDays * 86400000;
        return list.filter(i => i.time >= oldest).slice(0, maxItems);
    }
    function commit(list: var) {
        items = prune(list);
        store.save({items: items});
    }
    function record(n: var, held: bool) {
        if (!enabled)
            return;
        const app = n.appName || "Sistema";
        const old = _uids[n.id];
        const entry = {
            uid: old || Date.now() + "-" + n.id,
            app: app,
            summary: n.summary || "",
            body: excluded.includes(app) ? "" : (n.body || ""),
            time: Date.now(),
            held: held,
            icon: n.desktopEntry || n.appIcon || ""
        };
        _uids[n.id] = entry.uid;
        if (!store.ready) {
            _early = [entry].concat(_early);
            return;
        }
        commit([entry].concat(items.filter(i => i.uid !== entry.uid)));
    }
    function forget(id: int) {
        delete _uids[id];
    }
    function remove(uid: string) {
        commit(items.filter(i => i.uid !== uid));
    }
    function clear() {
        _early = [];
        commit([]);
    }
    function toggleExcluded(app: string) {
        const list = excluded.includes(app) ? excluded.filter(a => a !== app) : excluded.concat([app]);
        Config.prefs = Object.assign({}, Config.prefs, {"nh.excl": list});
        // Lo ya guardado de una app excluida también pierde el texto.
        if (list.includes(app))
            commit(items.map(i => i.app === app ? Object.assign({}, i, {body: ""}) : i));
    }

    onMaxItemsChanged: if (store.ready) commit(items)
    onMaxDaysChanged: if (store.ready) commit(items)
    Timer {
        interval: 3600000
        repeat: true
        running: store.ready
        onTriggered: root.commit(root.items)
    }

    JsonStore {
        id: store
        file: "notifications.json"
        fallback: ({items: []})
        onLoaded: data => {
            root.commit(root._early.concat(data.items ?? []));
            root._early = [];
        }
    }
}
