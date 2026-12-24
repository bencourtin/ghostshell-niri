// node tests/weather.test.js
const fs = require("fs"), assert = require("assert"), path = require("path");
const src = fs.readFileSync(path.join(__dirname, "../services/WeatherCalc.js"), "utf8").replace(".pragma library", "");
const names = [...src.matchAll(/^function (\w+)/gm)].map(m => m[1]);
const W = new Function(src + "\nreturn {" + names.join(",") + "}")();

assert.deepEqual([W.temp(28, "c"), W.temp(28, "f"), W.temp(-0.3, "c") + 0], [28, 82, 0]);
assert.deepEqual([W.wind(36, "kmh"), W.wind(36, "ms"), W.wind(36, "mph")], [36, 10, 22]);
assert.equal(W.pressure(1013.25, "mmhg"), 760);
assert.deepEqual([0, 44, 225, 359, -90].map(d => W.direction(d)[0]), ["N", "NE", "SO", "N", "O"]);
assert.deepEqual([2, 5, 7, 10, 11].map(v => W.uvLevel(v).name), ["bajo", "moderado", "alto", "muy alto", "extremo"]);
assert.deepEqual([50, 51, 101, 151, 201, 301].map(v => W.aqiLevel(v).name)[1], "Moderado");
assert.equal(W.trendText(-2.2, "hpa"), "Bajando 2 hPa en 3 h");
assert.equal(W.clock(-30), "23:30");

// Luna: horas del Observatorio Naval de EE. UU. (aa.usno.navy.mil), hora local.
const near = (got, want, what) => { const [h, m] = want.split(":"); const e = Math.abs(got - (h * 60 + +m)); console.log(what, W.clock(got), "oficial", want); assert(e <= 5, what + " error " + e); };
for (const [date, off, lat, lon, rise, set, name, lit] of [
    ["2026-12-24", 0, 51.48, 0, "16:08", "08:56", "Luna llena", 1],
    ["2026-12-30", 10, -33.87, 151.21, "23:21", "11:20", "Gibosa menguante", 0.58],
    ["2027-01-15", 9, 35.68, 139.69, "10:25", "23:55", "Luna creciente", 0.42]]) {
    const noon = Date.parse(date + "T12:00:00Z") - off * 3600000;
    const t = W.moonTimes(noon, off * 3600, lat, lon), p = W.moonPhase(noon);
    near(t.rise, rise, "sale"); near(t.set, set, "se pone");
    assert(Math.abs(p.lit - lit) < 0.05, "luz " + p.lit); console.log(p.name, p.lit.toFixed(2)); assert.equal(p.name, name);
}
// Resumen y consejos
const h = (hh, o) => Object.assign({iso: "2026-12-24T" + hh + ":00", uv: 0, rain: 0, gusts: 10}, o);
const day = {isDay: true, tempC: 28, humidity: 22, tonightC: 12, nextMaxC: 24, nextIsToday: false, gusts: 28, aqi: 62, unit: "c", next: [h("14", {uv: 9}), h("15", {uv: 7}), h("16", {uv: 4})], night: [h("14")]};
assert.equal(W.summary(day), "Día cálido y seco. El UV llega a 9; sigue alto hasta las 16:00. Esta noche baja a 12°.");
assert.deepEqual(W.advice(day).map(a => a[1]), ["Bloqueador FPS 50+", "Lentes de sol", "Chaqueta en la noche"]);
const wet = {...day, isDay: false, tempC: 5, humidity: 90, tonightC: 3, next: [], night: [h("22", {rain: 30}), h("23", {rain: 80, gusts: 55})], aqi: 120};
assert.equal(W.summary(wet), "Noche fría y húmeda. Puede llover desde las 23:00 (hasta 80 %). Baja a 3°. Mañana sube a 24°.");
assert.deepEqual(W.advice(wet).map(a => a[1]), ["Paraguas", "Abrigo", "Cuidado con las ráfagas", "Menos ejercicio afuera"]);
console.log("ok");
assert.equal(W.summary({...wet, tempC: 4, night: [h("22", {rain: 46})]}), "Noche fría y húmeda. Puede llover ya (hasta 46 %). Mañana sube a 24°.");
assert.equal(W.moonPhase(Date.parse("2026-12-24T22:30:00Z")).name, "Luna llena");
console.log("ok");
