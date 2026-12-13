.pragma library
// Binds.js: convierte los atajos leídos de niri en grupos legibles.
// Los atajos con la misma descripción se juntan en una fila ("Mod+← → H L").

var GROUPS = ["Shell y aplicaciones", "Ventanas y columnas", "Workspaces y monitores", "Sistema y multimedia"];

// acción de niri -> [grupo, descripción]
var ACTIONS = {
    "close-window": [1, "Cerrar ventana"],
    "focus-column-left": [1, "Mover el foco"], "focus-column-right": [1, "Mover el foco"],
    "focus-window-up": [1, "Mover el foco"], "focus-window-down": [1, "Mover el foco"],
    "move-column-left": [1, "Mover columna o ventana"], "move-column-right": [1, "Mover columna o ventana"],
    "move-window-up": [1, "Mover columna o ventana"], "move-window-down": [1, "Mover columna o ventana"],
    "focus-column-first": [1, "Ir a la primera / última columna"], "focus-column-last": [1, "Ir a la primera / última columna"],
    "move-column-to-first": [1, "Llevar columna al inicio / final"], "move-column-to-last": [1, "Llevar columna al inicio / final"],
    "consume-or-expel-window-left": [1, "Meter o sacar ventana de la columna"], "consume-or-expel-window-right": [1, "Meter o sacar ventana de la columna"],
    "consume-window-into-column": [1, "Meter ventana en la columna"],
    "expel-window-from-column": [1, "Sacar ventana de la columna"],
    "switch-preset-column-width": [1, "Siguiente ancho de columna"], "switch-preset-column-width-back": [1, "Ancho de columna anterior"],
    "switch-preset-window-height": [1, "Siguiente alto de ventana"], "reset-window-height": [1, "Alto automático"],
    "set-column-width": [1, "Ancho de columna − / +"], "set-window-height": [1, "Alto de ventana − / +"],
    "maximize-column": [1, "Maximizar columna"], "maximize-window-to-edges": [1, "Maximizar ventana"],
    "fullscreen-window": [1, "Pantalla completa"], "expand-column-to-available-width": [1, "Ocupar el ancho libre"],
    "center-column": [1, "Centrar columna"], "center-visible-columns": [1, "Centrar columnas visibles"],
    "toggle-window-floating": [1, "Flotante"], "switch-focus-between-floating-and-tiling": [1, "Foco entre flotante y mosaico"],
    "toggle-column-tabbed-display": [1, "Columna en pestañas"],
    "toggle-overview": [2, "Vista general"],
    "focus-workspace-down": [2, "Workspace abajo / arriba"], "focus-workspace-up": [2, "Workspace abajo / arriba"],
    "move-column-to-workspace-down": [2, "Llevar columna abajo / arriba"], "move-column-to-workspace-up": [2, "Llevar columna abajo / arriba"],
    "move-workspace-down": [2, "Mover el workspace"], "move-workspace-up": [2, "Mover el workspace"],
    "focus-workspace": [2, "Ir al workspace"], "move-column-to-workspace": [2, "Llevar columna al workspace"],
    "focus-monitor-left": [2, "Ir a otro monitor"], "focus-monitor-right": [2, "Ir a otro monitor"],
    "focus-monitor-up": [2, "Ir a otro monitor"], "focus-monitor-down": [2, "Ir a otro monitor"],
    "move-column-to-monitor-left": [2, "Llevar columna a otro monitor"], "move-column-to-monitor-right": [2, "Llevar columna a otro monitor"],
    "move-column-to-monitor-up": [2, "Llevar columna a otro monitor"], "move-column-to-monitor-down": [2, "Llevar columna a otro monitor"],
    "switch-layout": [3, "Cambiar idioma del teclado"],
    "screenshot": [3, "Capturar una zona"], "screenshot-screen": [3, "Capturar la pantalla"], "screenshot-window": [3, "Capturar la ventana"],
    "show-hotkey-overlay": [3, "Atajos de niri"],
    "toggle-keyboard-shortcuts-inhibit": [3, "Liberar los atajos capturados"],
    "power-off-monitors": [3, "Apagar pantallas"], "quit": [3, "Salir de niri"]
};

var KEYS = {
    Left: "←", Right: "→", Up: "↑", Down: "↓", Slash: "/", BracketLeft: "[", BracketRight: "]",
    Comma: ",", Period: ".", Minus: "−", Equal: "=", Space: "Espacio", Page_Up: "RePág", Page_Down: "AvPág",
    Home: "Inicio", End: "Fin", Escape: "Esc", Delete: "Supr", Print: "ImprPant",
    WheelScrollUp: "Rueda↑", WheelScrollDown: "Rueda↓", WheelScrollLeft: "Rueda←", WheelScrollRight: "Rueda→",
    XF86AudioRaiseVolume: "Vol +", XF86AudioLowerVolume: "Vol −", XF86AudioMute: "Silencio", XF86AudioMicMute: "Micrófono",
    XF86AudioPlay: "Play", XF86AudioStop: "Stop", XF86AudioPrev: "Anterior", XF86AudioNext: "Siguiente",
    XF86MonBrightnessUp: "Brillo +", XF86MonBrightnessDown: "Brillo −"
};

// [grupo, descripción] de un atajo. El título de la config manda sobre el nuestro.
function describe(bind) {
    var known = ACTIONS[bind.action];
    var spawn = bind.action === "spawn" || bind.action === "spawn-sh";
    var line = bind.args.join(" ");
    var group = known ? known[0] : (spawn ? 0 : 3);
    var media = /^XF86/.test(bind.key);
    if (media)
        group = 3;
    if (bind.title)
        return [group, bind.title];
    if (media) {
        if (/set-volume/.test(line))
            return [3, "Volumen"];
        if (/set-mute/.test(line))
            return [3, "Silenciar audio o micrófono"];
        if (/playerctl/.test(line))
            return [3, "Controlar la música"];
        if (/brightnessctl/.test(line))
            return [3, "Brillo"];
    }
    if (known)
        return [group, known[1]];
    return [group, spawn ? line : bind.action.replace(/-/g, " ")];
}

// "Mod+Ctrl+Left" -> {prefix: "Mod+Ctrl+", last: "←"}
function split(key) {
    var at = key.lastIndexOf("+");
    var last = key.slice(at + 1);
    return { prefix: key.slice(0, at + 1), last: KEYS[last] || last };
}

// "← ↓ H J Rueda↑ Rueda↓" -> "←↓ HJ Rueda↑↓": flechas, letras y rueda juntas.
function pack(list) {
    var out = [], at = {};
    list.forEach(function (key) {
        var wheel = key.indexOf("Rueda") === 0;
        var kind = wheel ? "wheel" : (/^[←→↑↓]$/.test(key) ? "arrow" : (/^[A-Z]$/.test(key) ? "letter" : ""));
        if (!kind) {
            out.push(key);
        } else if (at[kind] === undefined) {
            at[kind] = out.length;
            out.push(key);
        } else {
            out[at[kind]] += wheel ? key.slice(5) : key;
        }
    });
    return out.join(" ");
}

// Junta las teclas que comparten modificadores; 1 2 3 … 9 se vuelve "1…9".
function chips(keys) {
    var order = [], byPrefix = {};
    keys.forEach(function (key) {
        var parts = split(key);
        if (!byPrefix[parts.prefix]) {
            byPrefix[parts.prefix] = [];
            order.push(parts.prefix);
        }
        byPrefix[parts.prefix].push(parts.last);
    });
    return order.map(function (prefix) {
        var list = byPrefix[prefix];
        var numbers = list.length > 2 && list.every(function (k, i) {
            return /^\d$/.test(k) && Number(k) === Number(list[0]) + i;
        });
        return prefix + (numbers ? list[0] + "…" + list[list.length - 1] : pack(list));
    });
}

function plain(text) {
    return text.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
}

// Grupos [{name, rows: [{what, keys, chips}]}] que coinciden con la búsqueda.
function groups(binds, query) {
    var rows = [], seen = {};
    binds.forEach(function (bind) {
        var d = describe(bind);
        var id = d[0] + "|" + d[1];
        if (!seen[id]) {
            seen[id] = { group: d[0], what: d[1], keys: [], actions: {} };
            rows.push(seen[id]);
        }
        seen[id].keys.push(bind.key);
        seen[id].actions[bind.action + " " + bind.args.join(" ")] = true;
    });
    var q = plain(query.trim());
    return GROUPS.map(function (name, index) {
        return {
            name: name,
            rows: rows.filter(function (row) {
                if (row.group !== index)
                    return false;
                row.chips = chips(row.keys);
                return !q || plain([row.what, row.keys.join(" "), row.chips.join(" "), Object.keys(row.actions).join(" ")].join(" ")).indexOf(q) >= 0;
            })
        };
    }).filter(function (group) {
        return group.rows.length > 0;
    });
}

// Reparte los grupos en `count` columnas, siempre en la más corta.
function columns(list, count) {
    var out = [], height = [];
    for (var i = 0; i < count; i++) {
        out.push([]);
        height.push(0);
    }
    list.forEach(function (group) {
        var at = height.indexOf(Math.min.apply(null, height));
        out[at].push(group);
        height[at] += group.rows.length + 2;
    });
    return out;
}
