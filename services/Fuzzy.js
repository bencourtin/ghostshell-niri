.pragma library
// Fuzzy: coincidencia aproximada para el lanzador (al estilo de fzf).
//
// La idea: preparar cada nombre UNA vez (key) y, en cada tecla, solo comparar.
//   key("Zen Browser")        -> {low, words, initials}
//   match(clave, "zen bro")   -> {score, at: [posiciones que coinciden]} o null
//
// Los niveles están separados por más de 100 puntos: el uso frecuente (hasta
// 150 repartidos, ver Launcher.bonus) ordena dentro de un nivel, y casi nunca
// salta por encima de una coincidencia claramente mejor.

// Minúsculas y sin tildes, conservando el largo (para poder resaltar).
function fold(s) {
    s = String(s == null ? "" : s);
    var low = s.toLowerCase();
    if (low.length !== s.length) low = s;
    if (/^[\x00-\x7f]*$/.test(low)) return low;
    var out = "";
    for (var i = 0; i < low.length; i++) {
        var c = low[i].normalize("NFD").replace(/[\u0300-\u036f]/g, "");
        out += c.length === 1 ? c : low[i];
    }
    return out;
}

function isBreak(c) { return c === undefined || " -_./:·—()[]".indexOf(c) >= 0; }

function key(name) {
    var low = fold(name), words = [], initials = "";
    for (var i = 0; i < low.length; i++)
        if (!isBreak(low[i]) && isBreak(low[i - 1])) {
            words.push(i);
            initials += low[i];
        }
    return {low: low, words: words, initials: initials};
}

function span(from, n) {
    var out = [];
    for (var i = 0; i < n; i++) out.push(from + i);
    return out;
}

// Una sola palabra de la búsqueda (ya pasada por fold).
function one(k, q) {
    var low = k.low, at = low.indexOf(q);
    if (at === 0) return {score: 1000 - Math.min(60, low.length - q.length), at: span(0, q.length)};
    for (var i = 0; i < k.words.length; i++)
        if (low.startsWith(q, k.words[i]))
            return {score: 850 - Math.min(40, k.words[i]), at: span(k.words[i], q.length)};
    if (q.length > 1 && k.initials.startsWith(q))
        return {score: 720, at: k.words.slice(0, q.length)};
    if (at > 0) return {score: 600 - Math.min(40, at), at: span(at, q.length)};
    if (q.length < 2) return null;
    // Difusa: empieza en una palabra y no se desparrama ("frx" -> FiReFoX, pero
    // "nav" no encuentra "NVIDIA x serVer").
    for (var w = 0; w < k.words.length; w++) {
        var start = k.words[w];
        if (low[start] !== q[0]) continue;
        var hits = [start], j = start + 1;
        for (; j < low.length && hits.length < q.length; j++)
            if (low[j] === q[hits.length]) hits.push(j);
        if (hits.length === q.length && j - start <= q.length * 2 + 2)
            return {score: 300 - (j - start - q.length) * 5, at: hits};
    }
    return null;
}

// Todas las palabras de la búsqueda deben aparecer.
function match(k, query) {
    var parts = fold(query).split(/\s+/).filter(function (p) { return p; });
    if (!parts.length) return {score: 0, at: []};
    var score = Infinity, at = [];
    for (var i = 0; i < parts.length; i++) {
        var m = one(k, parts[i]);
        if (!m) return null;
        score = Math.min(score, m.score);
        at = at.concat(m.at);
    }
    return {score: score, at: at};
}

function escape(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}
// Texto con lo que coincide en color. Los títulos de ventana vienen de fuera:
// todo se escapa antes de pasar a StyledText.
function mark(name, at, color) {
    if (!at || !at.length) return escape(name);
    var on = {}, out = "", open = false;
    at.forEach(function (i) { on[i] = true; });
    for (var i = 0; i < name.length; i++) {
        if (!!on[i] !== open) {
            out += open ? "</font>" : "<font color=\"" + color + "\">";
            open = !open;
        }
        out += escape(name[i]);
    }
    return out + (open ? "</font>" : "");
}
