.pragma library
// Calc: calculadora, conversión de unidades y colores del lanzador.
//
// Todo con un analizador propio: nunca eval(). La calculadora es de "descenso
// recursivo": una función por nivel de precedencia, de menor a mayor:
//   suma -> producto -> signo -> potencia -> porcentaje -> número o paréntesis

function format(v) {
    if (!isFinite(v)) return "";
    var r = Number(v.toPrecision(12));
    return String(r).replace(".", ",");
}

function evaluate(input) {
    if (input.length > 256) return null;
    var src = input.replace(/×/g, "*").replace(/÷/g, "/").replace(/[−–]/g, "-").replace(/\*\*/g, "^");
    var tokens = src.match(/(?:\d+(?:[.,]\d*)?|[.,]\d+)|[a-zπ]+|[^\s]/gi) || [];
    var i = 0, depth = 0;
    var FN = {sqrt: Math.sqrt, raiz: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan,
        ln: Math.log, log: function (x) { return Math.log(x) / Math.LN10; }, abs: Math.abs};
    var K = {pi: Math.PI, "π": Math.PI, e: Math.E};
    function atom() {
        var t = tokens[i++];
        if (t === undefined || ++depth > 200) return NaN;
        if (t === "(") {
            var v = sum();
            return tokens[i++] === ")" ? v : NaN;
        }
        var name = t.toLowerCase();
        if (Object.prototype.hasOwnProperty.call(FN, name)) {
            if (tokens[i++] !== "(") return NaN;
            var arg = sum();
            return tokens[i++] === ")" ? FN[name](arg) : NaN;
        }
        if (Object.prototype.hasOwnProperty.call(K, name)) return K[name];
        return /^[\d.,]+$/.test(t) ? Number(t.replace(",", ".")) : NaN;
    }
    function percent() {
        var v = atom();
        while (tokens[i] === "%") { i++; v /= 100; }
        return v;
    }
    // 2^3^2 = 2^(3^2), y -2^2 = -(2^2).
    function power() {
        var v = percent();
        if (tokens[i] !== "^") return v;
        i++;
        return Math.pow(v, sign());
    }
    function sign() {
        if (tokens[i] === "-") { i++; return -sign(); }
        if (tokens[i] === "+") { i++; return sign(); }
        return power();
    }
    function product() {
        var v = sign();
        while (tokens[i] === "*" || tokens[i] === "/") {
            var op = tokens[i++], n = sign();
            v = op === "*" ? v * n : v / n;
        }
        return v;
    }
    function sum() {
        var v = product();
        while (tokens[i] === "+" || tokens[i] === "-") {
            var op = tokens[i++], n = product();
            v += op === "+" ? n : -n;
        }
        return v;
    }
    var value = sum();
    return i === tokens.length && isFinite(value) ? value : null;
}

// ¿Merece la pena analizarlo? Un número (o paréntesis), un operador y algo más.
// "7zip", "3d" y "2fa" no pasan; una fecha 2026-12-24 tampoco es una resta.
function looksMath(q) {
    return /^[\d\s.,()+\-*\/^%×÷−–]+$/.test(q) && /[\d)%]\s*[+\-*\/^×÷−–]\s*[\d(.,+\-]/.test(q)
        && !/^\s*\d{4}-\d\d?-\d\d?\s*$/.test(q);
}

function integerForms(v) {
    if (Math.floor(v) !== v || Math.abs(v) > 9007199254740991) return null;
    var s = v < 0 ? "-" : "", a = Math.abs(v);
    return {hex: s + "0x" + a.toString(16).toUpperCase(), bin: s + a.toString(2)};
}

// ---------- unidades ----------
// Cada magnitud usa una unidad base; el número es cuántas bases vale una.
var UNITS = {
    "Longitud": {m: 1, km: 1000, cm: 0.01, mm: 0.001, "µm": 1e-6, um: 1e-6, nm: 1e-9, mi: 1609.344, milla: 1609.344, millas: 1609.344, yd: 0.9144, ft: 0.3048, pie: 0.3048, pies: 0.3048, "in": 0.0254, pulgada: 0.0254, pulgadas: 0.0254, nmi: 1852, metro: 1, metros: 1},
    "Masa": {kg: 1, g: 0.001, mg: 1e-6, t: 1000, lb: 0.45359237, lbs: 0.45359237, libra: 0.45359237, libras: 0.45359237, oz: 0.028349523125, onza: 0.028349523125, onzas: 0.028349523125},
    "Volumen": {l: 1, ml: 0.001, m3: 1000, cm3: 0.001, gal: 3.785411784, galones: 3.785411784, qt: 0.946352946, cup: 0.2365882365, taza: 0.2365882365, tazas: 0.2365882365, floz: 0.0295735295625},
    "Superficie": {m2: 1, km2: 1e6, cm2: 1e-4, ha: 1e4, acre: 4046.8564224, acres: 4046.8564224, ft2: 0.09290304},
    "Velocidad": {"m/s": 1, "km/h": 1 / 3.6, kmh: 1 / 3.6, mph: 0.44704, kn: 1852 / 3600, nudos: 1852 / 3600},
    "Tiempo": {s: 1, ms: 0.001, min: 60, h: 3600, hora: 3600, horas: 3600, d: 86400, dia: 86400, dias: 86400, semana: 604800, semanas: 604800},
    "Datos": {b: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12, kib: 1024, mib: 1048576, gib: 1073741824, tib: 1099511627776},
    "Presión": {pa: 1, hpa: 100, kpa: 1000, bar: 1e5, atm: 101325, psi: 6894.757293168, mmhg: 133.322387415},
    "Energía": {j: 1, kj: 1000, cal: 4.184, kcal: 4184, wh: 3600, kwh: 3.6e6},
    "Potencia": {w: 1, kw: 1000, hp: 745.6998715823, cv: 735.49875},
    "Par": {"n·m": 1, nm_: 1, "kg·cm": 0.0980665, kgcm: 0.0980665},
    "Ángulo": {deg: Math.PI / 180, grados: Math.PI / 180, rad: 1}
};
var TEMP = {c: "°C", "°c": "°C", f: "°F", "°f": "°F", k: "K"};
var SHOW = {l: "L", ml: "mL", b: "B", kb: "kB", mb: "MB", gb: "GB", tb: "TB", kib: "KiB", mib: "MiB", gib: "GiB", tib: "TiB", pa: "Pa", hpa: "hPa", kpa: "kPa", mmhg: "mmHg", j: "J", kj: "kJ", wh: "Wh", kwh: "kWh", w: "W", kw: "kW", dia: "día", dias: "días", um: "µm", kgcm: "kg·cm"};

function plain(u) {
    return u.toLowerCase().replace(/í/g, "i").replace(/²/g, "2").replace(/³/g, "3");
}
function toC(v, u) { return u === "°F" ? (v - 32) * 5 / 9 : u === "K" ? v - 273.15 : v; }
function fromC(v, u) { return u === "°F" ? v * 9 / 5 + 32 : u === "K" ? v + 273.15 : v; }

// "12 km en mi" -> {kind, from, to, value, text, factor}; null si no lo es.
function convert(q) {
    var m = q.trim().match(/^([+-]?(?:\d+(?:[.,]\d*)?|[.,]\d+))\s*([a-zµ°\/·²³]+[23]?)\s+(?:en|a)\s+([a-zµ°\/·²³]+[23]?)$/i);
    if (!m) return null;
    var n = Number(m[1].replace(",", ".")), a = plain(m[2]), b = plain(m[3]);
    if (TEMP[a] && TEMP[b]) {
        var t = fromC(toC(n, TEMP[a]), TEMP[b]);
        return {kind: "Temperatura", from: format(n) + " " + TEMP[a], unit: TEMP[b], value: round(t), factor: ""};
    }
    for (var kind in UNITS) {
        var set = UNITS[kind];
        if (Object.prototype.hasOwnProperty.call(set, a) && Object.prototype.hasOwnProperty.call(set, b)) {
            var f = set[a] / set[b];
            return {kind: kind, from: format(n) + " " + (SHOW[a] || a), unit: SHOW[b] || b, value: round(n * f),
                factor: "1 " + (SHOW[a] || a) + " = " + round(f) + " " + (SHOW[b] || b)};
        }
    }
    return null;
}
// Hasta dos decimales, o cuatro cifras si es menor que uno.
function round(v) {
    return format(Math.abs(v) >= 1 ? Math.round(v * 100) / 100 : Number(v.toPrecision(4)));
}

// ---------- color ----------
function color(q) {
    var m = q.trim().match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i);
    if (!m) return null;
    var h = m[1].toLowerCase();
    if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
    var r = parseInt(h.slice(0, 2), 16), g = parseInt(h.slice(2, 4), 16), b = parseInt(h.slice(4), 16);
    var hi = Math.max(r, g, b) / 255, lo = Math.min(r, g, b) / 255, d = hi - lo, l = (hi + lo) / 2, hue = 0;
    if (d > 0) {
        var R = r / 255, G = g / 255, B = b / 255;
        hue = 60 * (hi === R ? ((G - B) / d + 6) % 6 : hi === G ? (B - R) / d + 2 : (R - G) / d + 4);
    }
    var sat = d === 0 ? 0 : d / (1 - Math.abs(2 * l - 1));
    return {hex: "#" + h, rgb: r + ", " + g + ", " + b,
        hsl: Math.round(hue) + "°, " + Math.round(sat * 100) + " %, " + Math.round(l * 100) + " %",
        dark: (r * 299 + g * 587 + b * 114) / 1000 < 140};
}
