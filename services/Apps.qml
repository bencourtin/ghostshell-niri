pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Apps: apps instaladas (archivos .desktop) para la pestaña Apps.
//
// DesktopEntries.applications ya trae todas las entradas visibles. Aquí se
// ordenan por uso (cuántas veces se abrieron desde el shell) y se filtran:
// coincide si el texto buscado está al inicio de alguna palabra del nombre,
// del nombre genérico o de las palabras clave.
//
//   Apps.search(texto)  lista ordenada
//   Apps.launch(entry)  abrir y contar el uso (~/.local/state/niri-shell/apps.json)

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var counts: usage.counts ?? {}
    readonly property var all: DesktopEntries.applications.values.filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))

    readonly property var categories: ["Dev", "Electrónica", "Juegos", "Social", "Media", "Sistema"]

    // Color de cada categoría (mockup); Dev usa el acento del tema.
    readonly property var categoryColors: ({"Electrónica": "#0f7a63", "Juegos": "#b4552d", "Social": "#3b63c4", "Media": "#8a4fa8", "Sistema": "#6b6f75"})
    function categoryColor(name: string): color {
        return categoryColors[name] ?? Theme.accent;
    }

    function category(entry): string {
        const overrides = Config.appCategories ?? {};
        const override = overrides[entry.id] ?? overrides[entry.id + ".desktop"];
        if (categories.includes(override)) return override;
        const tags = entry.categories || [];
        const has = (...names) => names.some(name => tags.includes(name));
        if (has("Electronics", "Engineering", "HamRadio") || /kicad|arduino|freecad|pulseview|sigrok|ltspice/i.test(entry.id)) return "Electrónica";
        if (has("Game") || /^(steam|com\.valvesoftware\.Steam)$/i.test(entry.id)) return "Juegos";
        if (has("Chat", "InstantMessaging", "VideoConference", "Email", "IRCClient", "Telephony")) return "Social";
        if (has("Development", "IDE", "TerminalEmulator", "WebBrowser", "TextEditor")) return "Dev";
        if (has("AudioVideo", "Audio", "Video", "Graphics", "Music", "Photography")) return "Media";
        return "Sistema";
    }

    // ---------- iconos ----------
    // Papirus trae su propio dibujo para algunos juegos (War Thunder era un
    // tanque). Steam instala el logo de verdad en ~/.local/share/icons: si está,
    // gana ese, en su tamaño más grande.
    property var steamIcons: ({})       // steam_icon_ID -> ruta
    function icon(name: string): string {
        return steamIcons[name] ? "file://" + steamIcons[name] : Quickshell.iconPath(name, true);
    }
    onAllChanged: steamScan.running = true      // al arrancar y al instalar un juego
    Process {
        id: steamScan
        command: ["find", Quickshell.env("HOME") + "/.local/share/icons/hicolor", "-name", "steam_icon_*.png"]
        stdout: StdioCollector {
            onStreamFinished: {
                const best = {}, size = {};
                for (const path of text.split("\n")) {
                    const m = path.match(/\/(\d+)x\d+\/apps\/(steam_icon_\d+)\.png$/);
                    if (m && Number(m[1]) > (size[m[2]] ?? 0)) {
                        size[m[2]] = Number(m[1]);
                        best[m[2]] = path;
                    }
                }
                if (JSON.stringify(best) !== JSON.stringify(root.steamIcons))
                    root.steamIcons = best;
            }
        }
    }

    function asText(v) {
        return Array.isArray(v) ? v.join(" ") : (v ?? "").toString();
    }

    // ---------- búsqueda ----------
    // Puntaje de una app para la búsqueda q (ya en minúsculas). 0 = no aparece.
    // De mejor a peor: nombre que empieza con q, palabra del nombre que empieza
    // con q, nombre que contiene q, coincidencia en nombre genérico / palabras
    // clave / comentario, y por último "difusa": las letras de q aparecen en
    // orden y cerca dentro del nombre ("frx" -> "FiReFoX").
    function score(app, q) {
        const name = app.name.toLowerCase();
        if (name.startsWith(q)) return 100;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 85;
        if (name.includes(q)) return 70;

        const extra = [app.genericName, asText(app.keywords), app.id]
            .join(" ").toLowerCase();
        if (extra.includes(q)) return 50;
        if ((app.comment ?? "").toLowerCase().includes(q)) return 30;

        return fuzzy(name, q) ? 20 : 0;
    }

    // Difusa con límites: la primera letra de q tiene que estar al comienzo de
    // una palabra, y el tramo que cubre la coincidencia no puede ser mucho más
    // largo que q. Sin esto "nav" encontraba "NVIDIA x serVer" (letras en orden
    // pero desparramadas por todo el nombre).
    function fuzzy(name, q) {
        for (let start = 0; start < name.length; start++) {
            const atWord = start === 0 || /[\s\-_.]/.test(name[start - 1]);
            if (!atWord || name[start] !== q[0]) continue;
            let i = 1, j = start + 1;
            for (; j < name.length && i < q.length; j++)
                if (name[j] === q[i]) i++;
            if (i === q.length && j - start <= q.length * 2 + 2) return true;
        }
        return false;
    }

    function search(query: string): var {
        const q = query.trim().toLowerCase();
        const uses = usage.counts ?? {};
        return all.map(app => ({app, score: q ? score(app, q) : 1}))
            .filter(row => row.score > 0)
            .sort((a, b) => b.score - a.score || (uses[b.app.id] ?? 0) - (uses[a.app.id] ?? 0) || a.app.name.localeCompare(b.app.name))
            .map(row => row.app);
    }

    function groups(query: string): var {
        const buckets = {};
        for (const name of categories) buckets[name] = [];
        for (const app of search(query))
            buckets[category(app)].push(app);
        return categories.filter(name => buckets[name].length).map(name => ({name, apps: buckets[name]}));
    }

    function launch(e) {
        const c = Object.assign({}, usage.counts ?? {});
        c[e.id] = (c[e.id] ?? 0) + 1;
        usage.counts = c;
        if (e.runInTerminal) {
            const cwd = e.workingDirectory ? ["--working-directory", e.workingDirectory] : [];
            Quickshell.execDetached(["alacritty", ...cwd, "-e", ...e.command]);
        } else {
            e.execute();
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/niri-shell/apps.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: usage
            property var counts: ({})
        }
    }
}
