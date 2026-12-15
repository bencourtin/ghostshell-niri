.pragma library
// Tecla de Qt -> nombre que usa niri.

var named = {};
function add(code, name) { named[code] = name; }
// Qt::Key_*
add(0x01000001, "Tab"); add(0x01000002, "Tab"); add(0x01000003, "BackSpace"); add(0x01000004, "Return");
add(0x01000005, "KP_Enter"); add(0x01000006, "Insert"); add(0x01000007, "Delete"); add(0x01000009, "Print");
add(0x01000010, "Home"); add(0x01000011, "End"); add(0x01000012, "Left"); add(0x01000013, "Up");
add(0x01000014, "Right"); add(0x01000015, "Down"); add(0x01000016, "Page_Up"); add(0x01000017, "Page_Down");
add(0x20, "Space"); add(0x2c, "Comma"); add(0x3c, "Comma"); add(0x2e, "Period"); add(0x3e, "Period");
add(0x2f, "Slash"); add(0x3f, "Slash"); add(0x2d, "Minus"); add(0x5f, "Minus"); add(0x3d, "Equal"); add(0x2b, "Equal");
add(0x5b, "BracketLeft"); add(0x7b, "BracketLeft"); add(0x5d, "BracketRight"); add(0x7d, "BracketRight");
add(0x3b, "Semicolon"); add(0x3a, "Semicolon"); add(0x27, "Apostrophe"); add(0x22, "Apostrophe");
// Con Mayús llega el símbolo: volver al número (distribución us).
"!@#$%^&*()".split("").forEach(function (c, i) { add(c.charCodeAt(0), String((i + 1) % 10)); });

function name(key) {
    if ((key >= 0x41 && key <= 0x5a) || (key >= 0x30 && key <= 0x39))
        return String.fromCharCode(key);
    if (key >= 0x01000030 && key <= 0x0100003b)
        return "F" + (key - 0x01000030 + 1);
    return named[key] || "";
}
// Shift, Control, Meta, Alt, AltGr, Super: se espera a la tecla que acompañan.
function isModifier(key) {
    return (key >= 0x01000020 && key <= 0x01000023) || key === 0x01001103 || key === 0x01000053 || key === 0x01000054;
}
// Forma canónica para comparar combinaciones.
function canon(combo) {
    var parts = combo.toLowerCase().split("+");
    var last = parts.pop();
    return parts.map(function (m) { return m === "super" || m === "win" ? "mod" : m; }).sort().concat(last).join("+");
}
