pragma Singleton
import QtQuick
import Quickshell
import "Calculator.js" as Calculator

Singleton {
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

    readonly property var commands: [
        {name: "bloquear", target: "lock"},
        {name: "captura", target: "shot"},
        {name: "portapapeles", target: "clip"},
        {name: "privacidad", target: "priv"},
        {name: "actualizaciones", target: "updates"},
        {name: "ajustes", target: "settings"},
        {name: "atajos", target: "keys"},
        {name: "avisos", target: "side:info"},
        {name: "fondos", target: "walls"},
        {name: "modo juego", target: "game"},
        {name: "perfil normal", target: "profile:normal"},
        {name: "perfil programar", target: "profile:dev"},
        {name: "perfil electrónica", target: "profile:elec"},
        {name: "perfil jugar", target: "profile:play"},
        {name: "energía", target: "power"},
        {name: "enfoque", target: "focus"},
        {name: "historial", target: "history"}
    ]
    readonly property var available: commands.filter(c => c.target !== "profile:elec" || Config.electronics.enabled)

    function results(query: string): var {
        const q = query.trim().toLowerCase();
        if (q.startsWith(">"))
            return available.filter(c => c.name.includes(q.slice(1).trim()))
                .map(c => ({kind: "command", group: "Comandos", name: "> " + c.name, target: c.target}));
        const value = Calculator.result(q);
        if (value !== null)
            return [{kind: "calc", group: "Calculadora · Intro para copiar", name: q + " = " + value, value}, askRow(query)];

        // Los comandos también salen sin ">", desde tres letras y por el principio
        // del nombre, para no llenar de comandos una búsqueda de apps.
        const rows = q.length < 3 ? [] : available.filter(c => c.name.startsWith(q))
            .map(c => ({kind: "command", group: "Comandos", name: "> " + c.name, target: c.target}));
        for (const w of Object.values(Niri.windows)) {
            if (((w.title || "") + " " + (w.app_id || "")).toLowerCase().includes(q))
                rows.push({kind: "window", group: "Ventanas", name: w.title || w.app_id, id: w.id});
        }
        for (const group of Apps.groups(q))
            for (const app of group.apps)
                rows.push({kind: "app", group: group.name, name: app.name, app});
        if (q)
            rows.push(askRow(query));
        return rows;
    }

    function askRow(query: string): var {
        const text = query.trim();
        return {kind: "chat", group: "Chat IA", name: "Preguntar a la IA: " + text, text};
    }

    function activate(row) {
        if (!row) return;
        const output = Panels.output;
        if (row.kind === "command" && row.target.startsWith("profile:")) {
            Panels.close();
            Profiles.request(row.target.slice(8));
            return;
        }
        if (row.kind === "command" && row.target === "focus") {
            Panels.close();
            Focus.start();
            return;
        }
        if (row.kind === "command" && row.target !== "lock") {
            Panels.open(row.target, output);
            return;
        }
        if (row.kind === "chat") {
            Panels.open("side:chat", output);
            Chat.send(row.text);
            return;
        }
        Panels.close();
        switch (row.kind) {
        case "app": Apps.launch(row.app); break;
        case "window": Niri.focusWindow(row.id); break;
        case "calc": Quickshell.clipboardText = row.value; break;
        case "command": Quickshell.execDetached(["qs", "-c", "lock", "-n"]); break;
        }
    }
}
