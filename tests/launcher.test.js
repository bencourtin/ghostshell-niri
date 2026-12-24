// node tests/launcher.test.js   (carga los .js de QML quitando el .pragma)
const fs = require("fs"), path = require("path"), assert = require("assert");
const load = (f, names) => new Function(fs.readFileSync(path.join(__dirname, "../services", f), "utf8").replace(".pragma library", "") + `;return {${names}}`)();
const F = load("Fuzzy.js", "fold,key,match,mark"), C = load("Calc.js", "evaluate,format,looksMath,convert,color,integerForms");

const calc = {"2*(3+4)^2": 98, "2^3^2": 512, "-2^2": -4, "1280*0,19": 243.2, "10%*200": 20, "7-2-1": 4, "2--3": 5, "sqrt(16)+1": 5, "8/4/2": 1, "2*-3": -6, "2^-1": 0.5};
for (const [q, v] of Object.entries(calc)) assert.ok(Math.abs(C.evaluate(q) - v) < 1e-9, q + " = " + C.evaluate(q));
for (const q of ["2+", "(2", "2 3", "constructor", "1/0", "alert(1)", "toString(1)", ""]) assert.strictEqual(C.evaluate(q), null, q);
for (const q of ["2*(3+4)^2", "1,5+2", "2--3", "50%*3"]) assert.ok(C.looksMath(q), q);
for (const q of ["7zip", "3d", "2fa", "42", "-5", "2026-12-24", "c++", "a-b", "gtk-4"]) assert.ok(!C.looksMath(q), q);
assert.strictEqual(C.convert("12 km en mi").value, "7,46");
assert.strictEqual(C.convert("30 °C en °F").value, "86");
assert.strictEqual(C.convert("30 c a f").value, "86");
assert.strictEqual(C.convert("1 GiB en MB").value, "1073,74");
assert.strictEqual(C.convert("5 km en kg"), null);
assert.strictEqual(C.convert("5 constructor en km"), null);
assert.deepStrictEqual([C.color("#5ee6d0").rgb, C.color("#5ee6d0").hsl], ["94, 230, 208", "170°, 73 %, 64 %"]);
assert.strictEqual(C.color("5ee6d0"), null);
assert.deepStrictEqual(C.integerForms(98), {hex: "0x62", bin: "1100010"});

const s = (n, q) => F.match(F.key(n), q)?.score ?? 0;
assert.ok(s("Firefox", "fire") > s("Mi Firefox", "fire"));
assert.ok(s("Visual Studio Code", "vsc") > 0 && s("Firefox", "frx") > 0);
assert.strictEqual(s("NVIDIA X Server Settings", "nav"), 0);
assert.ok(s("Configuración", "configuracion") > 0 && s("Zen Browser", "bro zen") > 0);
assert.ok(!/<b>/.test(F.mark("<b>Fire&", [3, 4], "#fff")));

const keys = Array.from({length: 600}, (_, i) => F.key("Aplicación de prueba " + i + " " + i.toString(36)));
const t = process.hrtime.bigint();
for (let i = 0; i < 20; i++) keys.forEach(k => F.match(k, "prue 3"));
console.log("ok · 600 apps:", Number(process.hrtime.bigint() - t) / 2e7, "ms por búsqueda (node)");
