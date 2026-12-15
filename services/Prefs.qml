pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "SettingsSchema.js" as Schema

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Prefs: una sola puerta para las filas de Ajustes (SettingsSchema.js).
// Cada fila vive en su sitio: tu config de niri (NiriSettings), una clave que
// ya existía en config.json, o Config.prefs (solo lo que difiere del defecto).
// El resto del shell lee sus preferencias con Prefs.value(id).

Singleton {
    id: root

    readonly property var sections: Schema.sections
    readonly property var rich: Schema.rich
    readonly property var rows: {
        const out = {};
        for (const [section, data] of Object.entries(Schema.rich))
            for (const group of data.groups)
                for (const row of group.rows)
                    out[row.id] = Object.assign({section}, row);
        return out;
    }

    function isNiri(id: string): bool {
        return /^(win|in|ms|cu)\./.test(id) && rows[id]?.t !== "btn";
    }
    function isKey(id: string): bool {
        return rows[id]?.t === "key" && id.startsWith("k.");
    }

    function def(id: string): var {
        if (isNiri(id))
            return NiriSettings.base.values[id];
        if (isKey(id))
            return NiriSettings.base.keys[id] ?? "";
        if (id === "st.oll" || id === "st.dock" || id === "pw.prof")
            return value(id);      // estado del sistema: no tiene "de fábrica"
        if (id === "st.steam" || id === "st.disc")
            return spawned(id);
        return rows[id].def;
    }
    function value(id: string): var {
        const row = rows[id];
        if (isNiri(id))
            return NiriSettings.value(id);
        if (isKey(id))
            return NiriSettings.key(id);
        if (id === "pw.prof")
            return system.profile;
        if (id === "st.oll" || id === "st.dock")
            return system[id === "st.oll" ? "ollama" : "docker"] === "enabled";
        if ((id === "st.steam" || id === "st.disc") && spawned(id))
            return true;
        if (row.cfg) {
            const [group, key] = row.cfg.split(".");
            return Config[group][key];
        }
        return Config.prefs[id] ?? (id === "st.steam" || id === "st.disc" ? false : row.def);
    }
    function set(id: string, v: var) {
        const row = rows[id];
        if (isNiri(id))
            return NiriSettings.set(id, v);
        if (isKey(id))
            return NiriSettings.setKey(id, v);
        if (id === "pw.prof") {
            Quickshell.execDetached(["powerprofilesctl", "set", ({ahorro: "power-saver", equilibrado: "balanced", rendimiento: "performance"})[v]]);
            again.restart();
            return;
        }
        if (row.cfg) {
            const [group, key] = row.cfg.split(".");
            Config[group][key] = v;
            return;
        }
        const next = Object.assign({}, Config.prefs);
        if (v === row.def)
            delete next[id];
        else
            next[id] = v;
        Config.prefs = next;
        if (id.startsWith("st."))
            NiriSettings.check();
    }
    function changed(id: string): bool {
        const d = def(id);
        return rows[id].t !== "btn" && !na(id) && d !== undefined && value(id) !== d;
    }
    function reset(id: string) {
        if (changed(id))
            set(id, def(id));
    }

    function spawned(id: string): bool {
        return NiriSettings.base.spawns.join("\n").includes(id === "st.steam" ? "steam" : "discord");
    }

    // Motivo por el que una fila está bloqueada ("" = se puede usar).
    function na(id: string): string {
        const row = rows[id];
        if (row.na)
            return row.na;
        const base = NiriSettings.base;
        if ((id === "win.ffm" || id === "win.warp") && base.values[id] === true)
            return "Está en tu config.kdl; niri no permite apagarlo desde un include";
        if (isKey(id) && !(id in base.keys))
            return "No está en tu config.kdl";
        if (["st.shell", "st.pol", "st.wp"].includes(id))
            return "Solo lectura: lo define tu config.kdl";
        if (["st.clip", "st.idle"].includes(id))
            return "Parte del shell";
        if ((id === "st.steam" || id === "st.disc") && spawned(id))
            return "Solo lectura: está en tu config.kdl";
        const needs = {"st.wech": "wechat", "st.spot": "spotify", "st.oll": "ollama.service", "st.dock": "docker.service", "ime.open": "fcitx5-configtool", "pw.prof": "powerprofilesctl"}[id];
        if (needs && !system.has.includes(needs))
            return "No está instalado";
        return "";
    }

    // Lo que muestran las filas de solo lectura del inicio.
    function shown(id: string): var {
        const spawns = NiriSettings.base.spawns.join("\n");
        if (id === "st.shell")
            return spawns.includes("niri-shell");
        if (id === "st.pol")
            return spawns.includes("polkit");
        if (id === "st.wp")
            return spawns.includes("wallpaper");
        if (id === "st.clip" || id === "st.idle")
            return true;
        return value(id);
    }

    function options(id: string): var {
        if (id === "cu.th") {
            const names = Array.from(new Set(["default", ...system.cursors, String(value(id))]));
            return names.map(n => [n, n === "default" ? "del sistema" : n]);
        }
        const row = rows[id];
        const list = row.o ?? [];
        const v = value(id);
        // Un valor tuyo que no está entre las opciones también se muestra.
        return v === undefined || list.some(o => o[0] === v) ? list : [...list, [v, String(v)]];
    }

    // ---------- GPU ----------
    readonly property string gpuCommand: system.gpuWatts > 0 ? "sudo nvidia-smi -pl " + Math.round(system.gpuWatts * value("gp.lim") / 100) : ""

    // ---------- estado del sistema ----------
    property var system: ({profile: "equilibrado", ollama: "", docker: "", has: [], cursors: [], gpuWatts: 0})
    function probe() {
        if (!prober.running)
            prober.running = true;
    }
    // Enciende o apaga el arranque de un servicio; el sistema pide la contraseña.
    function enableService(id: string, on: bool) {
        Quickshell.execDetached(["systemctl", on ? "enable" : "disable", id === "st.oll" ? "ollama.service" : "docker.service"]);
        again.restart();
    }
    Timer {
        id: again
        interval: 1500
        onTriggered: root.probe()
    }
    Process {
        id: prober
        // Script fijo, sin datos de fuera: `sh -c` es seguro aquí.
        command: ["sh", "-c", `
            echo "profile $(powerprofilesctl get 2>/dev/null)"
            echo "ollama $(systemctl is-enabled ollama.service 2>/dev/null)"
            echo "docker $(systemctl is-enabled docker.service 2>/dev/null)"
            echo "gpu $(nvidia-smi --query-gpu=power.default_limit --format=csv,noheader,nounits 2>/dev/null | head -n1)"
            for c in wechat spotify fcitx5-configtool powerprofilesctl; do command -v $c >/dev/null && echo "has $c"; done
            for u in ollama.service docker.service; do systemctl cat $u >/dev/null 2>&1 && echo "has $u"; done
            for d in /usr/share/icons/*/cursors "$HOME"/.icons/*/cursors "$HOME"/.local/share/icons/*/cursors; do [ -d "$d" ] && basename "\${d%/cursors}" | sed 's/^/cursor /'; done
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {profile: "equilibrado", ollama: "", docker: "", has: [], cursors: [], gpuWatts: 0};
                for (const line of text.split("\n")) {
                    const [tag, ...rest] = line.split(" ");
                    const v = rest.join(" ");
                    if (tag === "profile")
                        out.profile = ({"power-saver": "ahorro", balanced: "equilibrado", performance: "rendimiento"})[v] ?? "equilibrado";
                    else if (tag === "ollama" || tag === "docker")
                        out[tag] = v;
                    else if (tag === "gpu")
                        out.gpuWatts = parseFloat(v) || 0;
                    else if (tag === "has")
                        out.has.push(v);
                    else if (tag === "cursor")
                        out.cursors.push(v);
                }
                root.system = out;
            }
        }
    }
    Component.onCompleted: probe()
}
