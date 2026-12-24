.pragma library
// WeatherCalc: lo que el panel del clima calcula en el equipo, sin red ni IA.
//   unidades, niveles de UV y aire, viento en palabras, luna, resumen y consejos.
// Todo recibe valores métricos (°C, km/h, hPa). Pruebas: tests/weather.test.js

// ---------- unidades ----------
function temp(c, unit) { return Math.round(unit === "f" ? c * 9 / 5 + 32 : c); }
function wind(kmh, unit) {
    if (unit === "ms") return Math.round(kmh / 3.6 * 10) / 10;
    return Math.round(unit === "mph" ? kmh / 1.609344 : kmh);
}
function pressure(hpa, unit) { return Math.round(unit === "mmhg" ? hpa * 0.750062 : hpa); }
const WIND = {kmh: "km/h", ms: "m/s", mph: "mph"};
const PRESSURE = {hpa: "hPa", mmhg: "mmHg"};

// Número para mostrar, con coma decimal.
function num(v) { return String(v).replace(".", ","); }

// ---------- niveles ----------
// Colores con significado propio: no siguen al tema (regla del handoff).
const GREEN = "#4ade80", YELLOW = "#fbbf24", ORANGE = "#fb923c", RED = "#fb7185", VIOLET = "#c084fc";
function uvLevel(v) {
    const u = Math.round(v);
    if (u <= 2) return {name: "bajo", color: GREEN};
    if (u <= 5) return {name: "moderado", color: YELLOW};
    if (u <= 7) return {name: "alto", color: ORANGE};
    if (u <= 10) return {name: "muy alto", color: RED};
    return {name: "extremo", color: VIOLET};
}
// Escala de EE. UU. (US AQI).
function aqiLevel(v) {
    if (v <= 50) return {name: "Bueno", color: GREEN, tip: "Buen aire para estar afuera."};
    if (v <= 100) return {name: "Moderado", color: YELLOW, tip: "Personas muy sensibles: eviten el esfuerzo largo al aire libre."};
    if (v <= 150) return {name: "Malo si eres sensible", color: ORANGE, tip: "Niños, mayores y personas con asma: menos esfuerzo afuera."};
    if (v <= 200) return {name: "Malo", color: RED, tip: "Mejor reducir el esfuerzo al aire libre."};
    if (v <= 300) return {name: "Muy malo", color: VIOLET, tip: "Evita el ejercicio afuera y cierra las ventanas."};
    return {name: "Peligroso", color: VIOLET, tip: "Quédate en interiores con las ventanas cerradas."};
}

// Dirección DESDE la que sopla (0 = norte).
const DIRS = [["N", "Del norte"], ["NE", "Del noreste"], ["E", "Del este"], ["SE", "Del sureste"], ["S", "Del sur"], ["SO", "Del suroeste"], ["O", "Del oeste"], ["NO", "Del noroeste"]];
function direction(deg) { return DIRS[Math.round((((deg % 360) + 360) % 360) / 45) % 8]; }

// Escala de Beaufort resumida; el riesgo lo deciden las ráfagas.
function windText(kmh, gusts) {
    const name = kmh < 2 ? "Calma: el humo sube recto"
        : kmh < 12 ? "Brisa ligera: apenas mueve las hojas"
        : kmh < 20 ? "Brisa suave: mueve hojas y ramas finas"
        : kmh < 29 ? "Brisa moderada: levanta polvo y papeles"
        : kmh < 39 ? "Brisa fresca: se mueven los árboles pequeños"
        : kmh < 50 ? "Viento fuerte: cuesta usar paraguas"
        : kmh < 62 ? "Viento muy fuerte: cuesta caminar en contra"
        : "Temporal: evita salir";
    return name + (gusts > 60 ? ". Ráfagas peligrosas." : gusts > 40 ? ". Cuidado con las ráfagas." : ".");
}
function visibilityText(km) { return km >= 10 ? "Buena" : km >= 4 ? "Regular" : km >= 1 ? "Reducida" : "Muy baja"; }
function cloudText(p) { return p < 10 ? "Cielo limpio" : p < 40 ? "Algunas nubes" : p < 75 ? "Nubes y claros" : "Cubierto"; }
function trendText(delta, unit) {
    if (delta === null) return "Sin tendencia";
    const d = Math.abs(pressure(delta, unit));
    return Math.abs(delta) < 1 || d === 0 ? "Estable" : (delta > 0 ? "Subiendo " : "Bajando ") + d + " " + PRESSURE[unit] + " en 3 h";
}

// ---------- horas locales ("AAAA-MM-DDTHH:MM") ----------
function localIso(ms, offsetSec) { return new Date(ms + offsetSec * 1000).toISOString().slice(0, 16); }
function minutes(iso) { return Number(iso.slice(11, 13)) * 60 + Number(iso.slice(14, 16)); }
function clock(min) {
    const m = ((Math.round(min) % 1440) + 1440) % 1440;
    return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
}

// Tramo del día con UV alto (6 o más): {from, to} en horas, o null.
function uvBand(hours) {
    const high = hours.filter(h => Math.round(h.uv) >= 6).map(h => Number(h.iso.slice(11, 13)));
    return high.length ? {from: high[0], to: high[high.length - 1] + 1} : null;
}

// ---------- resumen y consejos ----------
// d: {isDay, tempC, humidity, tonightC, nextMaxC, nextIsToday, gusts, aqi, unit,
//     next: [horas que quedan hoy], night: [próximas 12 h]}
// Reglas simples; los umbrales son los del handoff.
function advice(d) {
    const uv = Math.max(0, ...d.next.map(h => h.uv)), rain = Math.max(0, ...d.night.map(h => h.rain));
    const gusts = Math.max(d.gusts, ...d.night.map(h => h.gusts)), out = [];
    if (rain > 40) out.push(["rain", "Paraguas"]);
    if (Math.round(uv) >= 8) out.push(["sun", "Bloqueador FPS 50+"], ["eye", "Lentes de sol"]);
    if (d.tonightC !== null && d.tonightC < 15) out.push(["thermometer", d.tempC < 15 ? "Abrigo" : "Chaqueta en la noche"]);
    if (gusts > 40) out.push(["wind", "Cuidado con las ráfagas"]);
    if (d.aqi !== null && d.aqi > 100) out.push(["warning", "Menos ejercicio afuera"]);
    return out;
}
function summary(d) {
    const t = d.tempC, fem = !d.isDay;
    const o = fem ? "a" : "o";
    let first = (fem ? "Noche " : "Día ") + (t >= 30 ? "caluros" + o : t >= 24 ? "cálid" + o : t >= 16 ? "templad" + o : t >= 8 ? "fresc" + o : "frí" + o);
    first += d.humidity < 30 ? " y sec" + o : d.humidity > 80 ? " y húmed" + o : "";
    const parts = [first + "."];
    const wet = d.night.find(h => h.rain > 40);
    if (wet) {
        const top = Math.max(...d.night.map(h => h.rain));
        parts.push("Puede llover " + (wet === d.night[0] ? "ya" : "desde las " + wet.iso.slice(11, 16)) + " (hasta " + top + " %).");
    }
    const band = uvBand(d.next);
    if (band) {
        const uv = Math.round(Math.max(...d.next.map(h => h.uv)));
        parts.push("El UV llega a " + uv + "; sigue alto hasta las " + clock(band.to * 60) + ".");
    }
    if (d.tonightC !== null && t - d.tonightC >= 2)
        parts.push((d.isDay ? "Esta noche baja a " : "Baja a ") + temp(d.tonightC, d.unit) + "°.");
    if (!d.isDay && d.nextMaxC !== null)
        parts.push((d.nextIsToday ? "Hoy" : "Mañana") + " sube a " + temp(d.nextMaxC, d.unit) + "°.");
    return parts.join(" ");
}

// ---------- luna ----------
// Posición con los términos principales de Meeus. Contra el Observatorio Naval de
// EE. UU. las horas salen a pocos minutos (tests/weather.test.js).
const RAD = Math.PI / 180, DAY = 86400000, TILT = RAD * 23.4397;
function days2000(ms) { return ms / DAY - 0.5 + 2440588 - 2451545; }
function equatorial(l, b) {
    return {
        ra: Math.atan2(Math.sin(l) * Math.cos(TILT) - Math.tan(b) * Math.sin(TILT), Math.cos(l)),
        dec: Math.asin(Math.sin(b) * Math.cos(TILT) + Math.cos(b) * Math.sin(TILT) * Math.sin(l))
    };
}
function moonAt(d) {
    const L = 218.316 + 13.176396 * d, M = RAD * (134.963 + 13.064993 * d), F = RAD * (93.272 + 13.229350 * d);
    const D = RAD * (297.850 + 12.190749 * d), S = RAD * (357.5291 + 0.98560028 * d), sin = Math.sin;
    const lon = L + 6.289 * sin(M) + 1.274 * sin(2 * D - M) + 0.658 * sin(2 * D) + 0.214 * sin(2 * M) - 0.186 * sin(S) - 0.114 * sin(2 * F);
    const lat = 5.128 * sin(F) + 0.281 * sin(M + F) + 0.278 * sin(M - F) + 0.173 * sin(2 * D - F);
    return Object.assign(equatorial(RAD * lon, RAD * lat), {dist: 385001 - 20905 * Math.cos(M)});
}
function sunAt(d) {
    const M = RAD * (357.5291 + 0.98560028 * d);
    return equatorial(M + RAD * (1.9148 * Math.sin(M) + 0.02 * Math.sin(2 * M) + 0.0003 * Math.sin(3 * M)) + RAD * 102.9372 + Math.PI, 0);
}
function moonAltitude(ms, lat, lon) {
    const d = days2000(ms), m = moonAt(d);
    const H = RAD * (280.16 + 360.9856235 * d) + RAD * lon - m.ra, phi = RAD * lat;
    return Math.asin(Math.sin(phi) * Math.sin(m.dec) + Math.cos(phi) * Math.cos(m.dec) * Math.cos(H));
}
// phase: 0 nueva, 0.25 creciente, 0.5 llena, 0.75 menguante. lit: 0..1.
function moonPhase(ms) {
    const d = days2000(ms), s = sunAt(d), m = moonAt(d), AU = 149598000;
    const phi = Math.acos(Math.sin(s.dec) * Math.sin(m.dec) + Math.cos(s.dec) * Math.cos(m.dec) * Math.cos(s.ra - m.ra));
    const inc = Math.atan2(AU * Math.sin(phi), m.dist - AU * Math.cos(phi));
    const angle = Math.atan2(Math.cos(s.dec) * Math.sin(s.ra - m.ra), Math.sin(s.dec) * Math.cos(m.dec) - Math.cos(s.dec) * Math.sin(m.dec) * Math.cos(s.ra - m.ra));
    const phase = 0.5 + 0.5 * inc * (angle < 0 ? -1 : 1) / Math.PI;
    const names = [[0.23, "Luna creciente"], [0.27, "Cuarto creciente"], [0.5, "Gibosa creciente"], [0.73, "Gibosa menguante"], [0.77, "Cuarto menguante"], [2, "Luna menguante"]];
    const lit = (1 + Math.cos(inc)) / 2;
    // Llena y nueva por la luz: un día antes o después se ven igual.
    return {phase, lit, name: lit > 0.98 ? "Luna llena" : lit < 0.02 ? "Luna nueva" : names.find(n => phase < n[0])[1]};
}
// Salida y puesta dentro del día local que contiene `ms`, en minutos (o null).
function moonTimes(ms, offsetSec, lat, lon) {
    const start = Math.floor((ms + offsetSec * 1000) / DAY) * DAY - offsetSec * 1000;
    const height = min => moonAltitude(start + min * 60000, lat, lon) - 0.133 * RAD;
    const out = {rise: null, set: null};
    let before = height(0);
    for (let m = 10; m <= 1440; m += 10) {
        const after = height(m);
        if ((before < 0) !== (after < 0)) {
            const at = m - 10 + 10 * before / (before - after);
            if (before < 0) out.rise = out.rise ?? at;
            else out.set = out.set ?? at;
        }
        before = after;
    }
    return out;
}
