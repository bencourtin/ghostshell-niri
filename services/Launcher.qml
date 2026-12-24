pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Fuzzy.js" as Fuzzy
import "Calc.js" as Calc

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Launcher: el cerebro del lanzador (panels/LauncherWindow.qml lo dibuja).
//
//   mode + text  ->  rebuild()  ->  rows   (lista de resultados)
//
// Un modo por prefijo: "" todo · > acciones · w ventanas · c portapapeles ·
// = calculadora · zh traducir · : emojis · p procesos · s ajustes · @ sesiones ·
// f archivos · ? web. Lo rápido (apps, ventanas, acciones) se busca en memoria y
// responde en la misma tecla; lo lento (archivos, diccionario...) lo hace
// LauncherHelper y se añade al llegar, si la búsqueda no cambió (gen).
//
// Una fila:
//   {id, group, name, sub, hint, at: [posiciones que coinciden],
//    glyph | icon | letter, running, acts(), preview()}
// acts() y preview() son funciones: solo se calculan para la fila elegida.
// Una acción: {t: texto, k: tecla a mostrar, key: Qt.Key_X (con Ctrl), run(),
//   stay: no cerrar, ask: {title, body, ok} = pedir confirmación antes}

Singleton {
    id: root

    // ---------- estado ----------
    property string mode: "home"
    property string text: ""
    property bool allPicked: false     // "Todo" elegido con el chip, aún sin texto
    property var rows: []
    property int index: 0
    property int took: 0               // ms de la última búsqueda
    property string badge: ""          // "cálculo automático"...
    property var asking: null          // acción que espera confirmación
    property string note: ""
    property bool open: false
    property int gen: 0
    property int openMs: 0
    property var keyMs: []             // tecla -> cuadro pintado (últimas 500)

    readonly property bool reduced: Config.advanced.animations !== "full" || Theme.anim.scale === 0
    readonly property var row: rows[index] ?? null
    property int extraRev: 0
    property var extra: ({})           // datos que llegan después, por id de fila
    readonly property var acts: row ? (extraRev, row.acts()) : []
    readonly property var preview: row ? (extraRev, row.preview()) : null

    signal textReset(string text)      // el campo debe mostrar este texto
    signal entered                     // cambió el modo: animar las filas
    property real enteredAt: 0
    onEntered: enteredAt = Date.now()

    // ---------- modos ----------
    readonly property var modes: [
        {id: "home", name: "Inicio", key: "", icon: "home", ph: "Apps, ventanas, cálculo o > comando"},
        {id: "all", name: "Todo", key: "", icon: "apps", ph: "Apps, ventanas, cálculo o > comando"},
        {id: "act", name: "Acciones", key: ">", icon: "bolt", ph: "Buscar una acción del shell…"},
        {id: "win", name: "Ventanas", key: "w", icon: "window", ph: "Buscar ventanas abiertas…"},
        {id: "clip", name: "Portapapeles", key: "c", icon: "clipboard", ph: "Buscar en el portapapeles…"},
        {id: "calc", name: "Calculadora", key: "=", icon: "calculator", ph: "2*(3+4)^2 · 12 km en mi"},
        {id: "zh", name: "Traducir", key: "zh", icon: "language", ph: "Español, pinyin o 汉字…"},
        {id: "emoji", name: "Emojis", key: ":", icon: "emoji", ph: "Buscar un emoji…"},
        {id: "proc", name: "Procesos", key: "p", icon: "cpu", ph: "Buscar procesos…"},
        {id: "set", name: "Ajustes", key: "s", icon: "sliders", ph: "Buscar un ajuste…"},
        {id: "ses", name: "Sesiones", key: "@", icon: "layers", ph: "Buscar sesiones o proyectos…"},
        {id: "file", name: "Archivos", key: "f", icon: "file", ph: "Nombre del archivo (dos letras o más)…", hidden: true},
        {id: "web", name: "Web", key: "?", icon: "globe", ph: "Buscar en la web…", hidden: true},
        {id: "gpu", name: "GPU", key: "> gpu", icon: "gpu", ph: "Elige un límite…", hidden: true}
    ]
    readonly property var info: modes.find(m => m.id === mode)
    readonly property var chips: modes.filter(m => !m.hidden && enabled(m.id))
    function enabled(id: string): bool {
        return id === "home" || id === "all" || id === "gpu" || id === "web" || Prefs.value("la." + id);
    }

    function setMode(id: string, rest: string) {
        const old = mode;
        mode = id;
        allPicked = id === "all" && !rest;
        text = rest;
        textReset(rest);
        if (old === "proc" || id === "proc")
            LauncherHelper.ask({op: "procs", on: id === "proc"});
        if (id === "clip" && old !== "clip")
            Clipboard.refresh();
        if (id === "ses" && old !== "ses")
            LauncherHelper.ask({op: "projects", folders: Array.from(Config.launcher.projects)});
        if (id === "emoji")
            emojiFile.path = Quickshell.shellPath("data/emojis-es.json");
        if (id === "gpu" || id === "act")
            LauncherHelper.ask({op: "gpu"});
        if (id === "proc")
            procs = [];
        entered();
        rebuild(false);
    }
    // Cada tecla. Un prefijo escrito pasa a ser el modo y desaparece del texto;
    // las letras necesitan un espacio detrás ("w " sí, "war" no).
    function type(t: string) {
        if (mode === "home" || mode === "all") {
            const m = t.match(/^(zh|[wcpsf])\s(.*)$/i) || t.match(/^([>=:@?])\s*(.*)$/);
            const to = m ? modes.find(x => x.key === m[1].toLowerCase()) : null;
            if (to && enabled(to.id)) {
                setMode(to.id, m[2]);
                return;
            }
            const next = t.trim() || allPicked ? "all" : "home";
            if (next !== mode) {
                mode = next;
                entered();
            }
        }
        // "@ hola" o "> hola": el espacio tras el prefijo no cuenta.
        if (info.key && /^\s/.test(t)) {
            t = t.replace(/^\s+/, "");
            textReset(t);
        }
        text = t;
        rebuild(false);
    }
    // Retroceso con el campo vacío: quitar el prefijo.
    function backspace(): bool {
        if (text !== "" || mode === "home")
            return false;
        setMode(mode === "gpu" ? "act" : "home", "");
        return true;
    }
    function stepMode(delta: int) {
        const i = chips.findIndex(c => c.id === mode);
        setMode(chips[(i + delta + chips.length) % chips.length].id, "");
    }

    // ---------- abrir y cerrar ----------
    function begin() {
        note = "";
        extra = {};
        fileRows = [];
        open = true;
        mode = "home";
        allPicked = false;
        text = "";
        textReset("");
        entered();
        rebuild(false);
    }
    function finish() {
        open = false;
        asking = null;
        slow.stop();
        LauncherHelper.stop();
        procs = [];
        if (dirty) {
            dirty = false;
            saver.restart();
        }
    }

    // ---------- mover y activar ----------
    function select(i: int) {
        if (i < 0 || i >= rows.length || i === index)
            return;
        index = i;
        asking = null;
    }
    function move(delta: int) {
        if (rows.length)
            select((index + delta + rows.length) % rows.length);
    }
    // Primera fila de la sección siguiente o anterior.
    function section(delta: int) {
        const starts = rows.map((r, i) => i).filter(i => i === 0 || rows[i].group !== rows[i - 1].group);
        if (!starts.length)
            return;
        const at = starts.filter(i => i <= index).length - 1;
        select(starts[(at + delta + starts.length) % starts.length]);
    }
    function activate(n: int) {
        run(acts[n]);
    }
    function key(k: int): bool {
        const act = acts.find(a => a.key === k);
        if (act)
            run(act);
        return !!act;
    }
    function run(act) {
        if (!act || !row)
            return;
        if (act.ask) {
            asking = act;
            return;
        }
        commit(act);
    }
    function confirm() {
        const act = asking;
        asking = null;
        if (act)
            commit(act);
    }
    function commit(act) {
        const r = row;
        if (r && !r.quiet)
            use(r.id);
        note = "";
        if (!act.stay)
            Panels.close();
        act.run();
        if (act.stay && open)
            rebuild(true);
    }

    // ---------- uso: frecuencia y lo reciente ----------
    property var uses: ({})            // id -> [veces, última vez (ms)]
    property var calcLog: []           // [{e, r, t}]
    property bool dirty: false
    function use(id: string) {
        const u = uses[id] ?? [startCount(id), 0];
        uses[id] = [u[0] + 1, Date.now()];
        dirty = true;
        if (!open)
            finishLater.restart();
    }
    // Las apps ya tenían su cuenta de la pestaña Apps.
    function startCount(id: string): int {
        return id.startsWith("app:") ? (Apps.counts[id.slice(4)] ?? 0) : 0;
    }
    function bonus(id: string): real {
        const u = uses[id];
        const n = u ? u[0] : startCount(id);
        const h = u ? (Date.now() - u[1]) / 3600000 : 1e9;
        return Math.min(100, 18 * Math.log2(1 + n)) + (h < 1 ? 40 : h < 24 ? 25 : h < 168 ? 10 : 0);
    }
    Timer {
        id: finishLater
        interval: 0
        onTriggered: if (root.dirty && !root.open) {
            root.dirty = false;
            saver.restart();
        }
    }
    Timer {
        id: saver
        interval: 1500
        onTriggered: {
            // Solo lo útil: los 400 más recientes.
            const keep = {};
            for (const [id, u] of Object.entries(root.uses).sort((a, b) => b[1][1] - a[1][1]).slice(0, 400))
                keep[id] = u;
            store.setText(JSON.stringify({uses: keep, calc: root.calcLog}) + "\n");
        }
    }
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/niri-shell/launcher.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                root.uses = d.uses ?? {};
                root.calcLog = d.calc ?? [];
            } catch (e) {}
        }
    }

    // ---------- índice de apps ----------
    // Se prepara al arrancar y cuando cambian los .desktop; no en cada tecla.
    property var apps: []
    function indexApps() {
        apps = Apps.all.map(app => ({
            app: app, id: "app:" + app.id, name: app.name, key: Fuzzy.key(app.name), group: Apps.category(app),
            extra: Fuzzy.fold([app.genericName, Apps.asText(app.keywords), app.id].join(" ")),
            low: [app.id.toLowerCase(), (app.startupClass || "").toLowerCase()], icon: undefined
        }));
        icons.at = 0;
        icons.restart();
    }
    // Buscar un icono en el tema toca el disco: de ocho en ocho, sin parar la interfaz.
    Timer {
        id: icons
        property int at: 0
        interval: 15
        repeat: true
        onTriggered: {
            for (const a of root.apps.slice(at, at + 8))
                root.iconOf(a);
            at += 8;
            if (at >= root.apps.length)
                stop();
        }
    }
    function iconOf(a): string {
        if (a.icon === undefined)
            a.icon = Apps.icon(a.app.icon);
        return a.icon;
    }
    Timer {
        id: reindex
        interval: 200
        onTriggered: root.indexApps()
    }
    Connections {
        target: Apps
        function onAllChanged() { reindex.restart(); }
        function onSteamIconsChanged() { reindex.restart(); }
    }
    Connections {
        target: Config
        function onAppCategoriesChanged() { reindex.restart(); }
    }
    Component.onCompleted: reindex.start()

    function appOf(windowApp: string): var {
        const w = (windowApp || "").toLowerCase();
        return w ? apps.find(a => a.low.includes(w)) ?? null : null;
    }
    function windowsOf(a): var {
        return Object.values(Niri.windows).filter(w => a.low.includes((w.app_id || "").toLowerCase()) && w.app_id);
    }

    // =====================================================================
    // Construir la lista
    // =====================================================================
    function rebuild(keep: bool) {
        const start = Date.now();
        const id = keep ? row?.id : "";
        if (!keep) {
            asking = null;
            note = "";
            gen += 1;
        }
        badge = "";
        const q = text.trim();
        const next = ({home: homeRows, all: allRows, act: actRows, win: q => windowRows(q, 60), clip: clipRows, calc: calcRows, zh: zhRows,
            emoji: emojiRows, proc: procRows, set: setRows, ses: sessionRows, file: q => files(q, 30), web: webRows, gpu: gpuRows})[mode](q);
        const at = id ? next.findIndex(r => r.id === id) : 0;
        rows = next;
        index = at >= 0 ? at : Math.min(index, Math.max(0, next.length - 1));
        took = Date.now() - start;
        if (!keep)
            slow.restart();
    }
    // Tras 80 ms sin teclas: lo que necesita al ayudante.
    Timer {
        id: slow
        interval: 80
        onTriggered: {
            const q = root.text.trim();
            if ((root.mode === "file" || (root.mode === "all" && root.enabled("file") && !root.badge)) && q.length > 1)
                LauncherHelper.ask({op: "files", gen: root.gen, q: q, folders: Array.from(Config.launcher.folders)});
            if (root.mode === "zh" && q)
                LauncherHelper.ask({op: "dict", gen: root.gen, q: q});
        }
    }
    // Detalles de la fila elegida (no en cada flecha: al detenerse).
    onRowChanged: if (open) peek.restart()
    Timer {
        id: peek
        interval: 90
        onTriggered: {
            const p = root.row?.probe;
            if (root.open && p && !root.extra[root.row.id])
                LauncherHelper.ask(p);
        }
    }
    function learn(id: string, data) {
        extra[id] = data;
        extraRev += 1;
    }

    Connections {
        target: LauncherHelper
        function onReply(m) {
            if (!root.open)
                return;
            switch (m.op) {
            case "files":
                if (m.gen !== root.gen)
                    return;
                root.fileRows = m.rows;
                root.rebuild(true);
                break;
            case "dict":
                if (m.gen !== root.gen)
                    return;
                root.words = m.rows;
                root.noDict = m.missing === true;
                root.rebuild(true);
                break;
            case "projects":
                root.projects = m.rows;
                if (root.mode === "ses")
                    root.rebuild(true);
                break;
            case "procs":
                root.memTotal = m.total;
                // Con una confirmación a la vista la lista no se mueve.
                if (root.mode === "proc" && !root.asking) {
                    root.procs = m.rows;
                    root.rebuild(true);
                }
                break;
            case "peek":
                root.learn("file:" + m.path, m);
                break;
            case "repo":
                root.learn("proj:" + m.path, m);
                break;
            case "mem":
                if (root.apps[m.gen])
                    root.learn(root.apps[m.gen].id, m);
                break;
            case "gpu":
                root.gpu = m;
                if (root.mode === "gpu" || root.mode === "act")
                    root.rebuild(true);
                break;
            case "kill":
                root.note = m.ok ? "Señal enviada" : "No se terminó: " + m.error;
                break;
            }
        }
    }
    // Lo que cambia por fuera mientras se mira.
    Connections {
        target: Niri
        enabled: root.open && ["win", "all", "home"].includes(root.mode)
        function onWindowsChanged() { root.rebuild(true); }
    }
    Connections {
        target: Clipboard
        enabled: root.open && root.mode === "clip"
        function onEntriesChanged() { root.rebuild(true); }
    }
    readonly property string settingsStamp: open && mode === "set" ? [Audio.percent, Audio.muted, Audio.sink?.name, Toggles.nightLight, Theme.light, Config.general.doNotDisturb, Toggles.caffeine, Brightness.available, Brightness.value, Wallpapers.applying].join() : ""
    onSettingsStampChanged: if (settingsStamp) rebuild(true)
    readonly property string actionStamp: open && (mode === "act" || mode === "home") ? [GameMode.active, Capture.replaying, Profiles.current].join() : ""
    onActionStampChanged: if (actionStamp) rebuild(true)

    // ---------- utilidades ----------
    function copy(t: string) {
        Quickshell.execDetached(["wl-copy", "--", t]);
    }
    // Copiar y pegar en la ventana que recupera el foco al cerrar.
    function paste() {
        paster.restart();
    }
    Timer {
        id: paster
        interval: 320
        onTriggered: {
            if (Panels.current !== "")
                return;
            const term = /kitty|alacritty|foot|ghostty|wezterm|konsole|terminal/i.test(Niri.focusedWindow?.app_id ?? "");
            Quickshell.execDetached(term ? ["wtype", "-M", "ctrl", "-M", "shift", "-k", "v", "-m", "shift", "-m", "ctrl"] : ["wtype", "-M", "ctrl", "-k", "v", "-m", "ctrl"]);
        }
    }
    function ago(ms: real): string {
        if (!ms)
            return "nunca";
        const m = Math.floor((Date.now() - ms) / 60000);
        if (m < 1)
            return "ahora mismo";
        if (m < 60)
            return "hace " + m + " min";
        if (m < 1440)
            return "hace " + Math.floor(m / 60) + " h";
        const d = Math.floor(m / 1440);
        return d === 1 ? "ayer" : d < 30 ? "hace " + d + " días" : Qt.formatDate(new Date(ms), "d/M/yyyy");
    }
    function size(b: real): string {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1000 && i < 4) {
            b /= 1024;
            i++;
        }
        return (i && b < 10 ? b.toFixed(1).replace(".", ",") : Math.round(b)) + " " + u[i];
    }
    function short(path: string): string {
        const home = Quickshell.env("HOME");
        return path === home ? "~" : path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
    }
    // Filtra y ordena filas con nombre por coincidencia + uso.
    function rank(list: var, q: string): var {
        if (!q)
            return list;
        const out = [];
        for (const r of list) {
            const m = Fuzzy.match(Fuzzy.key(r.name), q);
            if (m)
                out.push([m.score + bonus(r.id), Object.assign(r, {at: m.at})]);
            else if (r.words && Fuzzy.fold(r.words).includes(Fuzzy.fold(q)))
                out.push([200 + bonus(r.id), r]);
        }
        return out.sort((a, b) => b[0] - a[0]).map(x => x[1]);
    }
    // Junta las filas del mismo grupo sin perder el orden de aparición.
    function gather(list: var): var {
        const by = new Map();
        for (const r of list) {
            if (!by.has(r.group))
                by.set(r.group, []);
            by.get(r.group).push(r);
        }
        return [].concat(...by.values());
    }

    // =====================================================================
    // Inicio y Todo
    // =====================================================================
    function homeRows(q: string): var {
        const recent = apps.filter(a => uses[a.id] || Apps.counts[a.app.id])
            .sort((a, b) => (uses[b.id]?.[1] ?? 0) - (uses[a.id]?.[1] ?? 0) || startCount(b.id) - startCount(a.id)).slice(0, 4);
        const out = recent.map(a => appRow(a, null, "RECIENTES"));
        if (enabled("ses")) {
            const last = Sessions.list.filter(s => uses["ses:" + s.id]).sort((a, b) => uses["ses:" + b.id][1] - uses["ses:" + a.id][1])[0] ?? Sessions.list[0];
            if (last)
                out.push(Object.assign(sessionRow(last, "HOY"), {hint: "@"}));
        }
        if (Hsk.enabled && Hsk.card)
            out.push({id: "hsk", group: "HOY", name: "Tarjetas HSK por repasar", sub: Hsk.done + " de " + Hsk.goal + " hechas hoy", glyph: "language",
                acts: () => [{t: "Empezar repaso", k: "Enter", run: () => IslandState.expanded = "hsk"}],
                preview: () => ({glyph: "language", tags: ["HSK", "Estudio"], bars: [["Repaso de hoy", Math.min(100, Hsk.done / Hsk.goal * 100), Hsk.done + " de " + Hsk.goal, true]]})});
        const quick = actions().filter(a => ["act:game", "act:shot", "act:replay"].includes(a.id));
        return out.concat(quick.map(a => Object.assign(a, {group: "ACCIONES RÁPIDAS"})));
    }

    function allRows(q: string): var {
        if (!q)
            return gather(apps.slice().sort((a, b) => bonus(b.id) - bonus(a.id)).slice(0, 30).map(a => appRow(a, null, a.group.toUpperCase())));
        const auto = detect(q);
        const out = auto.slice();
        if (enabled("win"))
            out.push(...windowRows(q, 6));
        const hits = [];
        const folded = Fuzzy.fold(q);
        for (const a of apps) {
            const m = Fuzzy.match(a.key, q);
            const score = m ? m.score : q.length > 1 && a.extra.includes(folded) ? 200 : 0;
            if (score)
                hits.push([score + bonus(a.id), a, m?.at]);
        }
        hits.sort((x, y) => y[0] - x[0] || x[1].name.localeCompare(y[1].name));
        // Por categoría, y primero la categoría de la mejor coincidencia.
        out.push(...gather(hits.slice(0, 14).map(h => appRow(h[1], h[2], h[1].group.toUpperCase()))));
        if (enabled("act") && q.length > 1)
            out.push(...rank(actions(), q).slice(0, 4).map(a => Object.assign(a, {group: "ACCIONES DEL SHELL"})));
        if (enabled("ses") && q.length > 1)
            out.push(...rank(Sessions.list.map(s => sessionRow(s, "SESIONES")), q).slice(0, 2));
        if (enabled("file") && !auto.length)
            out.push(...files(q, 6));
        return out.slice(0, 30);
    }

    function appRow(a, at, group: string): var {
        const windows = windowsOf(a);
        const more = Array.from(a.app.actions ?? []).slice(0, 2);
        const n = windows.length;
        const kind = a.app.genericName || a.app.comment || a.group;
        return {
            id: a.id, group: group, name: a.name, at: at, icon: iconOf(a), running: n > 0,
            sub: n ? kind + " · " + n + (n === 1 ? " ventana abierta" : " ventanas abiertas") : kind,
            probe: n ? {op: "mem", gen: apps.indexOf(a), pids: windows.map(w => w.pid).filter(Boolean)} : null,
            acts: () => [{t: "Abrir", k: "Enter", run: () => Apps.launch(a.app)}].concat(more.map((d, i) => ({t: d.name, k: i ? "" : "Ctrl+Enter", run: () => d.execute()}))),
            preview: () => {
                const mem = extra[a.id];
                const spaces = Array.from(new Set(windows.map(w => Niri.workspaces.find(s => s.id === w.workspace_id)?.idx).filter(Boolean))).sort();
                return {
                    icon: iconOf(a), tags: [a.group].concat(n ? ["Abierta"] : []),
                    bars: mem ? [["Memoria", mem.used / mem.total * 100, size(mem.used)]] : [],
                    kv: [["Última vez", uses[a.id] ? ago(uses[a.id][1]) : (startCount(a.id) ? "antes de hoy" : "nunca")]]
                        .concat(n ? [["Ventanas", n + (spaces.length ? " · escritorio " + spaces.join(" y ") : "")]] : [["Abierta", (uses[a.id]?.[0] ?? startCount(a.id)) + " veces"]])
                };
            }
        };
    }

    // ---------- cálculo, conversión y color sin prefijo ----------
    function detect(q: string): var {
        if (q[0] === "#") {
            const c = Calc.color(q);
            if (!c)
                return [];
            badge = "color detectado";
            return [{id: "color", quiet: true, group: "COLOR", name: c.hex, sub: "Color · HEX", hint: "Enter", swatch: c.hex,
                acts: () => [{t: "Copiar HEX", k: "Enter", run: () => copy(c.hex)}, {t: "Copiar RGB", k: "Ctrl+Enter", run: () => copy("rgb(" + c.rgb + ")")},
                    {t: "Copiar HSL", run: () => copy("hsl(" + c.hsl.replace("°", "").replace(/ %/g, "%") + ")")}],
                preview: () => ({swatch: c.hex, dark: c.dark, tags: ["Color detectado"], kv: [["HEX", c.hex], ["RGB", c.rgb], ["HSL", c.hsl]]})}];
        }
        if (!/\d/.test(q))
            return [];
        if (/\s(en|a)\s/i.test(q)) {
            const c = Calc.convert(q);
            if (c)
                badge = "conversión automática";
            return c ? [convertRow(c)] : [];
        }
        if (Calc.looksMath(q)) {
            const v = Calc.evaluate(q);
            if (v !== null) {
                badge = "cálculo automático";
                return [calcRow(q, v, "CÁLCULO")];
            }
        }
        return [];
    }
    function convertRow(c): var {
        const full = c.value + " " + c.unit;
        return {id: "convert", quiet: true, group: "CONVERSIÓN", name: c.from + " = " + full, sub: c.kind, hint: "Enter", glyph: "calculator",
            acts: () => [{t: "Copiar resultado", k: "Enter", run: () => copy(c.value)}, {t: "Copiar con unidad", k: "Ctrl+Enter", run: () => copy(full)}],
            preview: () => ({big: c.value, tags: ["Conversión"], kv: [["Entrada", c.from], ["Salida", full]].concat(c.factor ? [["Factor", c.factor]] : [])})};
    }
    function calcRow(expr: string, v: real, group: string): var {
        const r = Calc.format(v), n = Calc.integerForms(v);
        const keep = () => {
            calcLog = [{e: expr, r: r, t: Date.now()}].concat(calcLog.filter(c => c.e !== expr)).slice(0, 20);
            dirty = true;
            finishLater.restart();
        };
        return {id: "calc", quiet: true, group: group, name: r, sub: expr, hint: "Enter", glyph: "calculator",
            acts: () => [{t: "Copiar resultado", k: "Enter", run: () => { copy(r); keep(); }}, {t: "Copiar expresión", k: "Ctrl+Enter", run: () => { copy(expr); keep(); }}]
                .concat(mode === "calc" || !enabled("calc") ? [] : [{t: "Abrir en modo calculadora", stay: true, run: () => setMode("calc", expr)}]),
            preview: () => ({big: r, tags: ["Cálculo"], kv: [["Expresión", expr]].concat(n ? [["Hexadecimal", n.hex], ["Binario", n.bin]] : [])})};
    }
    function calcRows(q: string): var {
        const out = [];
        const c = q ? Calc.convert(q) : null;
        const v = q && !c ? Calc.evaluate(q) : null;
        if (c)
            out.push(convertRow(c));
        if (v !== null)
            out.push(calcRow(q, v, "CALCULADORA"));
        return out.concat(calcLog.filter(h => h.e !== q).map((h, i) => ({id: "calc:" + i, quiet: true, group: "HISTORIAL", name: h.e + " = " + h.r, sub: ago(h.t), glyph: "clock",
            acts: () => [{t: "Copiar resultado", k: "Enter", run: () => copy(h.r)}, {t: "Volver a usar", k: "Ctrl+Enter", stay: true, run: () => setMode("calc", h.e)}],
            preview: () => ({big: h.r, tags: ["Historial"], kv: [["Expresión", h.e], ["Calculado", ago(h.t)]]})})));
    }

    // =====================================================================
    // > acciones del shell
    // =====================================================================
    function panel(id, name, sub, glyph, target, words): var {
        const out = Panels.output;
        return {id: "act:" + id, group: "PANELES", name: name, sub: sub, glyph: glyph, words: words,
            acts: () => [{t: "Abrir", k: "Enter", run: () => Panels.open(target, out)}],
            preview: () => ({glyph: glyph, tags: ["Shell"]})};
    }
    function actions(): var {
        const game = GameMode.active, replay = Capture.replaying;
        const g = "ACCIONES DEL SHELL";
        const list = [
            {id: "act:game", group: g, name: game ? "Desactivar modo juego" : "Activar modo juego", sub: "Sin animaciones ni avisos; libera VRAM", glyph: "bolt",
                acts: () => [{t: game ? "Desactivar" : "Activar", k: "Enter", run: () => GameMode.toggle()}, {t: "Abrir el menú de juegos", k: "Ctrl+Enter", run: () => Panels.open("games", Panels.output)}],
                preview: () => ({glyph: "bolt", tags: ["Shell"], kv: [["Estado", game ? "Activado" : "Desactivado"], ["Efecto", "Sin animaciones, avisos retenidos"]]})},
            {id: "act:shot", group: g, name: "Captura de área", sub: "Captura, texto (OCR) o grabación", glyph: "screenshot", hint: "Mod+Shift+S", words: "pantallazo screenshot ocr grabar",
                acts: () => [{t: "Capturar", k: "Enter", run: () => Panels.open("shot", Panels.output)}],
                preview: () => ({glyph: "screenshot", tags: ["Shell"], kv: [["Destino", "portapapeles y carpeta de capturas"]]})},
            {id: "act:replay", group: g, name: "Guardar repetición", sub: replay ? "Últimos " + Capture.replaySeconds + " s" : "La repetición está apagada", glyph: "record", words: "replay clip",
                acts: () => (replay ? [{t: "Guardar ahora", k: "Enter", run: () => Capture.saveReplay()}] : [{t: "Activar la repetición", k: "Enter", run: () => Capture.toggleReplay()}])
                    .concat(replay ? [{t: "Desactivar la repetición", k: "Ctrl+Enter", run: () => Capture.toggleReplay()}] : []),
                preview: () => ({glyph: "record", tags: ["Shell"], kv: [["Estado", replay ? "Grabando en memoria" : "Apagada"], ["Duración", Capture.replaySeconds + " s"]]})}
        ];
        for (const p of Profiles.list)
            list.push({id: "act:profile:" + p.id, group: g, name: "Perfil: " + p.name, sub: p.desc, glyph: "user", words: "cambiar perfil",
                acts: () => [{t: "Cambiar perfil", k: "Enter", run: () => Profiles.request(p.id)}],
                preview: () => ({glyph: "user", tags: ["Perfil"], kv: [["Perfil actual", Profiles.list.find(x => x.id === Profiles.current)?.name ?? "ninguno"], ["Hace", p.desc]]})});
        if (gpu.limit !== 0)
            list.push({id: "act:gpu", group: g, name: "Límite de potencia de la GPU", sub: "Pide confirmación y permisos", glyph: "gpu", words: "nvidia watts vatios",
                acts: () => [{t: "Elegir límite…", k: "Enter", stay: true, run: () => setMode("gpu", "")}],
                preview: () => ({glyph: "gpu", tags: ["Requiere permisos"], bars: gpu.max ? [["Límite actual", gpu.limit / gpu.max * 100, Math.round(gpu.limit) + " W de " + Math.round(gpu.max) + " W", true]] : []})});
        if (Focus.enabled)
            list.push({id: "act:focus", group: g, name: "Empezar enfoque", sub: "Bloque de " + Prefs.value("fo.dur") + " min", glyph: "clock", words: "pomodoro concentración",
                acts: () => [{t: "Empezar", k: "Enter", run: () => Focus.start()}], preview: () => ({glyph: "clock", tags: ["Enfoque"]})});
        list.push({id: "act:lock", group: g, name: "Bloquear la pantalla", sub: "Pide tu contraseña al volver", glyph: "lock", words: "lock",
            acts: () => [{t: "Bloquear", k: "Enter", run: () => Quickshell.execDetached(["qs", "-c", "lock", "-n"])}], preview: () => ({glyph: "lock", tags: ["Sesión"]})});
        return list.concat([
            panel("power", "Energía", "Apagar, reiniciar, suspender o salir", "power", "power", "apagado"),
            panel("settings", "Ajustes", "Todas las opciones del shell", "settings", "settings", "configuración"),
            panel("control", "Centro de control", "Red, sonido, brillo y perfiles", "sliders", "control", ""),
            panel("walls", "Fondos", "Elegir el fondo de pantalla", "image", "walls", "wallpaper"),
            panel("keys", "Mapa de atajos", "Todos tus atajos de niri", "keyboard", "keys", "teclado"),
            panel("clip", "Portapapeles completo", "Fijar, borrar y vaciar", "clipboard", "clip", ""),
            panel("history", "Historial de avisos", "Buscar en los avisos guardados", "bell", "history", "notificaciones"),
            panel("info", "Avisos", "Panel lateral de avisos", "bell", "side:info", "notificaciones"),
            panel("clima", "Clima", "Pronóstico y calidad del aire", "partly", "side:clima", "tiempo"),
            panel("priv", "Privacidad", "Quién usa cámara, micrófono y pantalla", "shield", "priv", ""),
            panel("updates", "Actualizaciones", "Paquetes pendientes", "download", "updates", "pacman"),
            panel("vram", "Memoria de la GPU", "Qué ocupa la VRAM", "gpu", "vram", "modelos ollama")
        ]);
    }
    function actRows(q: string): var {
        return rank(actions(), q);
    }

    // Vatios concretos, entre los límites que acepta la tarjeta.
    property var gpu: ({})
    function gpuRows(q: string): var {
        if (!gpu.limit)
            return [];
        const list = [];
        for (const pct of [100, 90, 80, 70, 60, 50]) {
            const w = Math.round(gpu.default * pct / 100);
            if (w < gpu.min || w > gpu.max || (q && !String(w).includes(q)))
                continue;
            const now = Math.round(gpu.limit) === w;
            list.push({id: "gpu:" + w, quiet: true, group: "LÍMITE DE POTENCIA", name: w + " W", sub: pct === 100 ? "De fábrica" : pct + " % del valor de fábrica", hint: now ? "actual" : "", glyph: "gpu",
                acts: () => [{t: "Aplicar " + w + " W", k: "Enter", ask: {title: "¿Limitar la GPU a " + w + " W?", body: "pkexec nvidia-smi -pl " + w + "\nEl sistema pedirá tu contraseña. Dura hasta reiniciar.", ok: "Aplicar"},
                    run: () => Quickshell.execDetached(["pkexec", "/usr/bin/nvidia-smi", "-pl", String(w)])}],
                preview: () => ({glyph: "gpu", tags: ["Requiere permisos"], bars: [["Nuevo límite", w / gpu.max * 100, w + " W", true], ["Límite actual", gpu.limit / gpu.max * 100, Math.round(gpu.limit) + " W", true]]})});
        }
        return list;
    }

    // =====================================================================
    // w ventanas
    // =====================================================================
    function windowRows(q: string, max: int): var {
        const list = [];
        for (const w of Object.values(Niri.windows)) {
            const a = appOf(w.app_id);
            const app = a?.name ?? w.app_id ?? "Ventana";
            const ws = Niri.workspaces.find(s => s.id === w.workspace_id);
            const title = w.title || app;
            let score = 1, at = [];
            if (q) {
                const m = Fuzzy.match(Fuzzy.key(title), q), n = Fuzzy.match(Fuzzy.key(app), q);
                if (!m && !n)
                    continue;
                // En títulos largos lo aproximado acierta por casualidad: no cuenta.
                score = Math.max(m && m.score >= 500 ? m.score : 0, n ? n.score : 0);
                if (!score)
                    continue;
                at = m && m.score >= 500 ? m.at : [];
            }
            list.push([score, ws?.idx ?? 99, {
                id: "win:" + w.id, quiet: true, group: "VENTANAS ABIERTAS", name: title, at: at, icon: a ? iconOf(a) : "", glyph: "window", running: w.is_focused,
                sub: app + " · escritorio " + (ws?.name || ws?.idx || "?") + (ws?.output ? " · " + ws.output : ""), hint: "",
                acts: () => [{t: "Ir a la ventana", k: "Enter", run: () => Niri.focusWindow(w.id)}, {t: "Cerrar ventana", k: "Ctrl+W", key: Qt.Key_W, stay: true, run: () => Niri.action("close-window", "--id", w.id)}],
                preview: () => ({icon: a ? iconOf(a) : "", glyph: "window", tags: ["Ventana"].concat(w.is_focused ? ["Con foco"] : [], w.is_floating ? ["Flotante"] : []),
                    kv: [["Programa", app], ["Escritorio", String(ws?.name || ws?.idx || "?")], ["Monitor", ws?.output ?? "?"], ["PID", String(w.pid ?? "?")]]})
            }]);
        }
        return list.sort((a, b) => b[0] - a[0] || a[1] - b[1]).slice(0, max).map(x => x[2]);
    }

    // =====================================================================
    // c portapapeles
    // =====================================================================
    function clipRows(q: string): var {
        const low = Fuzzy.fold(q);
        const list = Clipboard.entries.filter(e => !q || Fuzzy.fold(e.preview).includes(low));
        return list.filter(e => e.pinned).concat(list.filter(e => !e.pinned)).slice(0, 60).map(e => {
            const t = e.preview;
            const image = e.kind === "image";
            const link = !image && /^https?:\/\/\S+$/.test(t);
            const color = image || link ? null : Calc.color(t);
            const when = ago((e.time ?? 0) * 1000);
            const at = q ? Fuzzy.fold(t).indexOf(low) : -1;
            const kind = image ? "Imagen" : link ? "Enlace" : color ? "Color" : "Texto";
            const put = () => { Clipboard.copy(e.id); paste(); };
            return {
                id: "clip:" + e.id, quiet: true, group: e.pinned ? "FIJADO" : "COPIADO", name: t, at: at >= 0 ? Array.from({length: q.length}, (_, i) => at + i) : [],
                sub: kind + (e.pinned ? " · fijado" : " · " + when), glyph: e.pinned ? "pin" : image ? "image" : link ? "link" : "text", swatch: color?.hex,
                acts: () => [{t: "Pegar", k: "Enter", run: put}]
                    .concat(link ? [{t: "Abrir enlace", k: "Ctrl+Enter", run: () => Quickshell.execDetached(["xdg-open", t])}] : [])
                    .concat(image ? [{t: "Guardar en Imágenes", k: "Ctrl+S", key: Qt.Key_S, run: () => saveImage(e)}] : [])
                    .concat([{t: "Solo copiar", k: link || image ? "" : "Ctrl+Enter", run: () => Clipboard.copy(e.id)},
                        {t: e.pinned ? "Desfijar" : "Fijar", k: "Ctrl+P", key: Qt.Key_P, stay: true, run: () => Clipboard.pin(e.id)}]),
                preview: () => ({glyph: link ? "link" : "text", swatch: color?.hex, dark: color?.dark, image: image ? "file://" + e.path : "", tags: [kind].concat(e.pinned ? ["Fijado"] : []), body: image ? "" : t,
                    kv: (color ? [["RGB", color.rgb]] : link ? [["Dominio", t.split("/")[2]]] : image ? [["Datos", t]] : [["Caracteres", (t.length >= 500 ? "500 o más" : String(t.length))]]).concat([["Copiado", when]])})
            };
        });
    }
    function saveImage(e) {
        const ext = (e.mime || "image/png").split("/")[1].replace("jpeg", "jpg");
        const name = "Portapapeles " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + "." + ext;
        // -n: nunca pisa un archivo que ya exista.
        Quickshell.execDetached(["sh", "-c", "d=$(xdg-user-dir PICTURES 2>/dev/null || echo \"$HOME/Pictures\"); mkdir -p -- \"$d\" && cp -n -- \"$0\" \"$d/$1\" && notify-send -a Lanzador 'Imagen guardada' \"$d/$1\"", e.path, name]);
    }

    // =====================================================================
    // zh traducir
    // =====================================================================
    property var words: []
    property bool noDict: false
    function zhRows(q: string): var {
        if (!q)
            return [];
        const local = {id: "zh:model", quiet: true, group: "FRASES", name: "Traducir «" + q + "»", sub: Translator.enabled ? "Con el modelo local " + Translator.model : "El traductor está apagado en Ajustes", glyph: "language",
            acts: () => [{t: "Traducir en este equipo", k: "Enter", run: () => Translator.translate(q)}],
            preview: () => ({glyph: "language", tags: ["Ollama", "Local"], kv: [["Modelo", Translator.model]]})};
        if (noDict)
            return [{id: "zh:none", quiet: true, group: "DICCIONARIO", name: "Falta el diccionario local", sub: "Cómo crearlo: docs/lanzador.md", glyph: "info",
                acts: () => [{t: "Ver las instrucciones", k: "Enter", run: () => Quickshell.execDetached(["xdg-open", Quickshell.shellPath("docs/lanzador.md")])}], preview: () => ({glyph: "info"})}, local];
        return words.map((w, i) => {
            const gloss = w.es || w.en;
            const card = Hsk.deck.find(c => c.h === w.s);
            return {id: "zh:" + w.s + ":" + w.p, quiet: true, group: "DICCIONARIO LOCAL", name: w.s, sub: w.p + " · " + gloss, glyph: "language", hint: w.es ? "" : "en",
                acts: () => [{t: "Copiar", k: "Enter", run: () => copy(w.s)},
                    {t: card ? "Ya está en tus tarjetas" : "Añadir a tarjetas de estudio", k: "Ctrl+Enter", stay: true, run: () => note = Hsk.add(w.s, w.p, gloss.split(" · ").slice(0, 3).join(", ")) ? "Añadida a tus tarjetas HSK" : "Ya estaba en tus tarjetas"},
                    {t: "Copiar pinyin", run: () => copy(w.p)}],
                preview: () => ({big: w.s, cjk: true, tags: (card?.lv ? ["HSK " + card.lv] : []).concat(w.es ? ["Español"] : ["Solo en inglés"]), body: [w.es, w.en ? "en: " + w.en : ""].filter(Boolean).join("\n"),
                    kv: [["Pinyin", w.p]].concat(w.t !== w.s ? [["Tradicional", w.t]] : [])})};
        }).concat([local]);
    }

    // =====================================================================
    // : emojis
    // =====================================================================
    property var emojis: []
    FileView {
        id: emojiFile
        printErrors: true
        onLoaded: {
            root.emojis = JSON.parse(text()).map(e => ({c: e[0], n: e[1], t: e[2], g: e[3], tones: e[4], key: Fuzzy.key(e[1]), tags: " " + Fuzzy.fold(e[2])}));
            if (root.mode === "emoji")
                root.rebuild(true);
        }
    }
    // El motor de QML parte los emojis en dos mitades: se avanza a mano.
    function codes(s: string): string {
        const out = [];
        for (let i = 0; i < s.length; i++) {
            const c = s.codePointAt(i);
            out.push("U+" + c.toString(16).toUpperCase());
            if (c > 0xffff)
                i++;
        }
        return out.join(" ");
    }
    function emojiRows(q: string): var {
        let list;
        if (q) {
            const low = Fuzzy.fold(q);
            const hits = [];
            for (const e of emojis) {
                const m = Fuzzy.match(e.key, q);
                // En las etiquetas, solo a principio de palabra.
                const score = m && m.score >= 500 ? m.score : e.tags.includes(" " + low) ? 700 : 0;
                if (score)
                    hits.push([score + bonus("emoji:" + e.c), e, m && m.score >= 500 ? m.at : []]);
            }
            list = hits.sort((a, b) => b[0] - a[0]).slice(0, 30).map(h => [h[1], h[2], "EMOJIS"]);
        } else {
            const used = emojis.filter(e => uses["emoji:" + e.c]).sort((a, b) => uses["emoji:" + b.c][0] - uses["emoji:" + a.c][0]).slice(0, 12);
            list = used.map(e => [e, [], "MÁS USADOS"]).concat(emojis.filter(e => !used.includes(e)).slice(0, 30 - used.length).map(e => [e, [], "EMOJIS"]));
        }
        return list.map(([e, at, group]) => {
            const code = codes(e.c);
            const n = uses["emoji:" + e.c]?.[0] ?? 0;
            return {id: "emoji:" + e.c, group: group, name: e.n, at: at, sub: code + (n ? " · usado " + n + (n === 1 ? " vez" : " veces") : ""), letter: e.c,
                acts: () => [{t: "Copiar emoji", k: "Enter", run: () => copy(e.c)}, {t: "Pegar en la ventana activa", k: "Ctrl+Enter", run: () => { copy(e.c); paste(); }}, {t: "Copiar el nombre", run: () => copy(e.n)}],
                preview: () => ({letter: e.c, tags: e.t.split(" ").filter(Boolean).slice(0, 4), kv: [["Código", code], ["Grupo", e.g]].concat(e.tones ? [["Tonos de piel", "disponibles"]] : [])})};
        });
    }

    // =====================================================================
    // p procesos
    // =====================================================================
    property var procs: []
    property real memTotal: 1
    function duration(s: int): string {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return d ? d + (d === 1 ? " día " : " días ") + h + " h" : h ? h + " h " + m + " min" : m ? m + " min" : s + " s";
    }
    function percent(v: real): string {
        return (v < 10 ? v.toFixed(1).replace(".", ",") : Math.round(v)) + " %";
    }
    function procRows(q: string): var {
        const low = Fuzzy.fold(q);
        return procs.filter(p => !q || Fuzzy.fold(p.name + " " + p.comm).includes(low) || String(p.pid) === q).slice(0, 30).map(p => {
            const at = q ? Fuzzy.fold(p.name).indexOf(low) : -1;
            const end = (sig, word) => ({
                ask: {title: word + " " + p.name + "?", body: p.cmd + "\nPID " + p.pid + (sig === 9 ? " · SIGKILL: no podrá guardar nada" : " · SIGTERM: puede guardar antes de salir"), ok: sig === 9 ? "Forzar cierre" : "Terminar", danger: true},
                stay: true, run: () => LauncherHelper.ask({op: "kill", pid: p.pid, start: p.start, sig: sig})
            });
            return {
                id: "proc:" + p.pid, quiet: true, group: "PROCESOS · por uso de CPU", name: p.name, at: at >= 0 ? Array.from({length: q.length}, (_, i) => at + i) : [], glyph: "cpu", hint: percent(p.cpu),
                sub: "PID " + p.pid + (p.shell ? " · el propio shell" : p.keep ? " · sostiene la sesión" : p.n > 1 ? " · " + p.n + " procesos" : ""),
                acts: () => p.shell ? [
                    {t: "Reiniciar el shell", k: "Enter", ask: {title: "¿Reiniciar el shell?", body: "La barra desaparece un momento y vuelve. Tus ventanas no se tocan.", ok: "Reiniciar"}, run: () => restartShell()},
                    {t: "Ver el registro", k: "Ctrl+L", key: Qt.Key_L, run: () => Quickshell.execDetached(["alacritty", "--title", "Registro del shell", "-e", "qs", "log", "-f", "--pid", String(p.pid)])}
                ] : p.keep ? [] : [
                    Object.assign({t: "Terminar (pide confirmación)", k: "Enter"}, end(15, "¿Terminar")),
                    Object.assign({t: "Forzar cierre (SIGKILL)", k: "Ctrl+K", key: Qt.Key_K}, end(9, "¿Forzar el cierre de"))
                ],
                preview: () => ({glyph: "cpu", tags: p.shell ? ["Shell"] : p.keep ? ["Sistema", "Protegido"] : ["Tuyo"].concat(p.vram ? ["GPU"] : []),
                    bars: [["CPU", p.cpu, percent(p.cpu)], ["RAM", p.ram / memTotal * 100, size(p.ram) + " de " + size(memTotal)]].concat(p.gpu || p.vram ? [["GPU", p.gpu, p.gpu + " % · " + size(p.vram * 1048576)]] : []),
                    body: p.cmd, kv: [["Activo", duration(p.age)]].concat(p.keep && !p.shell ? [["Nota", "No se puede cerrar desde aquí"]] : [])})
            };
        });
    }
    function restartShell() {
        // Suelto del shell: sobrevive a su cierre y lo vuelve a abrir.
        Quickshell.execDetached(["sh", "-c", "qs kill --pid \"$1\"; sleep 0.6; exec qs -p \"$0\"", Quickshell.shellDir, String(Quickshell.processId)]);
    }

    // =====================================================================
    // s ajustes rápidos
    // =====================================================================
    function toggleRow(id, group, name, sub, glyph, on, flip, words): var {
        return {id: "set:" + id, group: group, name: name, sub: sub, glyph: glyph, hint: on ? "Encendido" : "Apagado", words: words,
            acts: () => [{t: on ? "Apagar" : "Encender", k: "Enter", stay: true, run: flip}],
            preview: () => ({glyph: glyph, tags: [group[0] + group.slice(1).toLowerCase()], kv: [["Estado", on ? "Encendido" : "Apagado"]]})};
    }
    function setRows(q: string): var {
        const outs = Audio.outputs, now = outs.find(o => Audio.selected(o));
        const list = [];
        if (Audio.ready)
            list.push({id: "set:vol", group: "AUDIO", name: "Volumen", sub: now?.name ?? "Salida", glyph: Audio.speakerIcon, hint: Audio.muted ? "Silencio" : Audio.percent + " %", words: "sonido audio",
                acts: () => [{t: "Subir 5 %", k: "Enter", stay: true, run: () => Audio.step(0.05)}, {t: "Bajar 5 %", k: "Ctrl+Enter", stay: true, run: () => Audio.step(-0.05)},
                    {t: Audio.muted ? "Quitar el silencio" : "Silenciar", k: "Ctrl+M", key: Qt.Key_M, stay: true, run: () => Audio.toggleMute()}],
                preview: () => ({glyph: Audio.speakerIcon, tags: ["Audio"], bars: [["Volumen", Audio.percent, Audio.percent + " %", true]], kv: [["Salida", now?.name ?? "—"]]})});
        for (const o of outs)
            list.push({id: "set:out:" + o.name, group: "AUDIO", name: "Salida: " + o.name, sub: Audio.label(o.node), glyph: o.kind === "Audífonos" ? "headphones" : "speaker", hint: o === now ? "Actual" : "", words: "audio auriculares hdmi parlantes",
                acts: () => o === now ? [] : [{t: "Usar esta salida", k: "Enter", stay: true, run: () => Audio.selectOutput(o)}],
                preview: () => ({glyph: o.kind === "Audífonos" ? "headphones" : "speaker", tags: ["Audio"], kv: [["Actual", now?.name ?? "—"]]})});
        if (Brightness.available)
            list.push({id: "set:bri", group: "PANTALLA Y ESTILO", name: "Brillo", sub: "Pantalla", glyph: "brightness", hint: Brightness.value + " %",
                acts: () => [{t: "Subir 10 %", k: "Enter", stay: true, run: () => Brightness.set(Brightness.value + 10)}, {t: "Bajar 10 %", k: "Ctrl+Enter", stay: true, run: () => Brightness.set(Brightness.value - 10)}],
                preview: () => ({glyph: "brightness", tags: ["Pantalla"], bars: [["Brillo", Brightness.value, Brightness.value + " %", true]]})});
        const s = "PANTALLA Y ESTILO";
        list.push(toggleRow("night", s, "Modo noche", "Tono cálido en la pantalla", "moon", Toggles.nightLight, () => Toggles.nightLight = !Toggles.nightLight, "luz nocturna"));
        list.push({id: "set:theme", group: s, name: "Tema claro u oscuro", sub: "Colores del fondo con Matugen", glyph: "palette", hint: Theme.light ? "Claro" : "Oscuro",
            acts: () => [{t: Theme.light ? "Cambiar a oscuro" : "Cambiar a claro", k: "Enter", stay: true, run: () => Config.theme.mode = Theme.light ? "dark" : "light"}, {t: "Regenerar colores", k: "Ctrl+Enter", stay: true, run: () => Theme.regenerate()}],
            preview: () => ({glyph: "palette", tags: ["Matugen"], kv: [["Actual", Theme.light ? "Claro" : "Oscuro"], ["Esquema", Config.theme.scheme]]})});
        list.push({id: "set:wall", group: s, name: "Siguiente fondo", sub: "Otro al azar de tu carpeta", glyph: "image", hint: Wallpapers.applying ? "Aplicando…" : "", words: "wallpaper",
            acts: () => [{t: "Cambiar fondo", k: "Enter", stay: true, run: () => Wallpapers.applyRandom()}, {t: "Elegir un fondo", k: "Ctrl+Enter", run: () => Panels.open("walls", Panels.output)}],
            preview: () => ({glyph: "image", tags: ["Matugen"], kv: [["Carpeta", short(Config.wallpaper.dir)]]})});
        list.push(toggleRow("dnd", "AVISOS", "No molestar", "Retiene los avisos", "bell-off", Config.general.doNotDisturb, () => Notifs.toggleDnd(), "notificaciones silencio"));
        list.push(toggleRow("caf", "SESIÓN", "Cafeína", "La pantalla no se bloquea sola", "bolt", Toggles.caffeine, () => Toggles.caffeine = !Toggles.caffeine, "bloqueo suspender"));
        return rank(list, q);
    }

    // =====================================================================
    // @ sesiones y proyectos
    // =====================================================================
    property var projects: []
    function sessionRow(s, group: string): var {
        const list = Sessions.apps(s);
        const does = [s.focus ? "enfoque" : "", s.dnd ? "no molestar" : "", s.game ? "modo juego" : "", s.replay ? "repetición" : ""].filter(Boolean);
        const profile = Profiles.all.find(p => p.id === s.profile);
        const opens = list.map(a => a.name + (a.ws ? " (" + a.ws + ")" : ""));
        return {id: "ses:" + s.id, group: group, name: s.name, sub: opens.concat(does).join(" · ") || "Vacía", glyph: "layers",
            acts: () => [{t: "Iniciar sesión", k: "Enter", run: () => Sessions.start(s)},
                {t: "Editar sesión", k: "Ctrl+E", key: Qt.Key_E, run: () => { Panels.settingsSection = "launcher"; Panels.open("settings", Panels.output); }}],
            preview: () => ({glyph: "layers", tags: ["Sesión"].concat(profile ? ["Perfil " + profile.name] : []),
                kv: [["Abre", opens.join(", ") || "nada"], ["Enciende", does.join(", ") || "nada"]].concat(s.focus && !Focus.enabled ? [["Enfoque", "apagado en Ajustes"]] : [], [["Última vez", ago(uses["ses:" + s.id]?.[1] ?? 0)]])})};
    }
    function sessionRows(q: string): var {
        const list = Sessions.list.map(s => sessionRow(s, "SESIONES DE TRABAJO"));
        const repos = projects.map(p => {
            const id = "proj:" + p.path;
            const name = p.path.split("/").pop();
            return {id: id, group: "PROYECTOS RECIENTES", name: name, sub: short(p.path) + " · " + ago(p.mtime * 1000), glyph: "folder", probe: {op: "repo", path: p.path},
                acts: () => [{t: "Abrir en Zed", k: "Enter", run: () => Sessions.spawn(["zed", p.path])},
                    {t: "Abrir en terminal", k: "Ctrl+Enter", run: () => Sessions.spawn(["alacritty", "--working-directory", p.path])},
                    {t: "Abrir en Nautilus", run: () => Sessions.spawn(["nautilus", p.path])}],
                preview: () => {
                    const n = extra[id]?.changes ?? -1;
                    return {glyph: "folder", tags: ["Git · " + (p.branch || "?")].concat(n > 0 ? [n + (n === 1 ? " cambio" : " cambios")] : n === 0 ? ["Sin cambios"] : []), kv: [["Ruta", short(p.path)], ["Último movimiento", ago(p.mtime * 1000)]]};
                }};
        });
        return q ? gather(rank(list.concat(repos), q)) : list.concat(repos.slice(0, 15));
    }

    // =====================================================================
    // f archivos y ? web
    // =====================================================================
    property var fileRows: []
    readonly property var kinds: ({md: "Markdown", pdf: "PDF", py: "Python", js: "JavaScript", qml: "QML", rs: "Rust", c: "C", cpp: "C++", h: "Cabecera C", png: "Imagen", jpg: "Imagen", jpeg: "Imagen", webp: "Imagen", mp4: "Vídeo", mkv: "Vídeo", zip: "Comprimido", json: "JSON", txt: "Texto", step: "CAD", stl: "Malla 3D"})
    function files(q: string, max: int): var {
        // Mientras llega la búsqueda nueva, lo anterior que aún coincide.
        const words = q.toLowerCase().split(/\s+/).filter(Boolean);
        if (q.length < 2)
            return [];
        return fileRows.filter(f => words.every(w => f.path.toLowerCase().includes(w))).slice(0, max).map(f => {
            const name = f.path.split("/").pop(), dir = f.path.slice(0, -name.length - 1) || "/";
            const ext = name.includes(".") ? name.split(".").pop().toLowerCase() : "";
            const image = ["png", "jpg", "jpeg", "webp"].includes(ext) && !f.dir;
            const at = name.toLowerCase().indexOf(words[0]);
            return {id: "file:" + f.path, group: "ARCHIVOS", name: name, at: at >= 0 ? Array.from({length: words[0].length}, (_, i) => at + i) : [], sub: short(dir), glyph: f.dir ? "folder" : image ? "image" : "file", probe: {op: "peek", path: f.path},
                acts: () => [{t: "Abrir", k: "Enter", run: () => Quickshell.execDetached(["xdg-open", f.path])}, {t: "Mostrar en carpeta", k: "Ctrl+Enter", run: () => Quickshell.execDetached(["nautilus", "--select", f.path])}, {t: "Copiar la ruta", run: () => copy(f.path)}],
                preview: () => {
                    const x = extra["file:" + f.path];
                    return {glyph: f.dir ? "folder" : "file", image: image ? "file://" + f.path.split("/").map(encodeURIComponent).join("/") : "", tags: [f.dir ? "Carpeta" : kinds[ext] ?? (ext ? ext.toUpperCase() : "Archivo")],
                        body: x?.text ?? "", kv: [["Modificado", ago(f.mtime * 1000)]].concat(x?.error ? [["Aviso", x.error]] : x ? [f.dir ? ["Contiene", (x.count ?? "?") + (x.count === 1 ? " elemento" : " elementos")] : ["Tamaño", size(x.size)]] : [])};
                }};
        });
    }
    function webRows(q: string): var {
        if (!Prefs.value("la.web"))
            return [{id: "web:off", quiet: true, group: "WEB", name: "La búsqueda web está apagada", sub: "Actívala en Ajustes > Lanzador", glyph: "globe",
                acts: () => [{t: "Abrir Ajustes", k: "Enter", run: () => { Panels.settingsSection = "launcher"; Panels.open("settings", Panels.output); }}],
                preview: () => ({glyph: "globe", kv: [["Hoy", "nada sale de este equipo"]]})}];
        if (!q)
            return [];
        return [{id: "web:go", quiet: true, group: "WEB", name: "Buscar «" + q + "»", sub: "DuckDuckGo, en tu navegador", glyph: "globe",
                acts: () => [{t: "Buscar", k: "Enter", run: () => Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)])}],
                preview: () => ({glyph: "globe", tags: ["Sale a internet"]})},
            {id: "web:ai", quiet: true, group: "CHAT IA", name: "Preguntar a la IA", sub: q, glyph: "chat",
                acts: () => [{t: "Enviar al chat", k: "Enter", run: () => { Panels.open("side:chat", Panels.output); Chat.send(q); }}],
                preview: () => ({glyph: "chat", tags: ["Sale a internet"], body: q})}];
    }

    // Si un perfil pide confirmación, mostrar sus botones.
    Connections {
        target: Profiles
        function onNeedsConfirm() {
            if (Panels.current !== "settings") {
                Panels.settingsSection = "env";
                Panels.open("settings", "");
            }
        }
    }

    // ---------- medir ----------
    function painted(ms: int) {
        keyMs = keyMs.slice(-499).concat([ms]);
    }
    function stats(): string {
        const s = keyMs.slice().sort((a, b) => a - b);
        return JSON.stringify({abrirMs: openMs, teclas: s.length, p50: s[Math.floor(s.length * 0.5)] ?? 0, p95: s[Math.floor(s.length * 0.95)] ?? 0, max: s[s.length - 1] ?? 0, apps: apps.length, filas: rows.length, modo: mode});
    }
}
