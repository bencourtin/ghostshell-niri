pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Interruptions: qué se cortaría al cerrar sesión, reiniciar o apagar.
//
// Solo se consulta al pedir la confirmación (scan()), nunca en segundo plano.
// Los comandos son arreglos fijos, sin shell.
//
//   ps -eo args=     flasheos, instalación de paquetes, compilaciones y agentes
//   docker ps        contenedores (solo reiniciar y apagar: cerrar sesión no
//                    los detiene)
//
// Además: ventanas abiertas (niri), música (MPRIS) y el chat del shell.
// La lista no es completa: no puede saber si hay cambios sin guardar.

Singleton {
    id: root

    readonly property bool scanning: ps.running || docker.running
    property var commands: []      // líneas de argumentos de cada proceso
    property var containers: []

    function scan() {
        if (scanning)
            return;
        commands = [];
        containers = [];
        ps.running = true;
        docker.running = true;
    }

    Process {
        id: ps
        command: ["ps", "-eo", "args="]
        stdout: StdioCollector {
            onStreamFinished: root.commands = text.split("\n").filter(l => l !== "")
        }
    }
    Process {
        id: docker
        // timeout: si el demonio no responde, la confirmación no queda colgada.
        command: ["timeout", "3", "docker", "ps", "--format", "{{.Names}}"]
        stdout: StdioCollector {
            onStreamFinished: root.containers = text.split("\n").filter(l => l !== "")
        }
    }

    // Nombres de programa de una línea: el ejecutable y, si es un intérprete,
    // también el script o módulo. Mirar solo ahí evita falsos positivos con
    // comandos que apenas mencionan un nombre en sus argumentos.
    function programs(line: string): var {
        const parts = line.split(/\s+/);
        const base = s => (s || "").split("/").pop();
        const names = [base(parts[0])];
        if (/^(python[\d.]*|node|bun)$/.test(names[0]))
            names.push(base(parts[1] === "-m" ? parts[2] : parts[1]));
        return names;
    }
    function running(wanted: var): var {
        const found = [];
        for (const line of commands)
            for (const name of programs(line))
                if (wanted.includes(name))
                    found.push(name);
        return found;
    }
    function unique(list: var): string {
        return Array.from(new Set(list)).join(", ");
    }

    // [{text, critical}] para la acción "out", "reboot" u "off".
    function list(action: string): var {
        const rows = [];
        const flash = running(["esptool", "esptool.py", "avrdude", "openocd", "st-flash", "dfu-util", "picotool"]);
        if (flash.length)
            rows.push({text: "flasheo de firmware (" + unique(flash) + ")", critical: true});
        if (Capture.recording)
            rows.push({text: "grabación de pantalla", critical: true});
        const packages = running(["pacman", "paru", "yay", "makepkg"]);
        if (packages.length)
            rows.push({text: "instalación de paquetes (" + unique(packages) + ")", critical: true});
        const build = running(["make", "ninja", "cargo", "cmake"]);
        if (build.length)
            rows.push({text: "compilación (" + unique(build) + ")", critical: false});
        for (const [name, label] of [["claude", "Claude Code"], ["codex", "Codex"]]) {
            const n = running([name]).length;
            if (n)
                rows.push({text: label + (n > 1 ? " · " + n + " procesos" : ""), critical: false});
        }
        if (action !== "out" && containers.length)
            rows.push({text: "docker: " + containers.join(", "), critical: false});
        if (Chat.busy)
            rows.push({text: "respuesta del chat IA a medias", critical: false});
        if (Media.active)
            rows.push({text: "música: " + (Media.active.trackTitle || Media.active.identity), critical: false});

        const apps = new Map();
        for (const w of Object.values(Niri.windows)) {
            const name = DesktopEntries.byId(w.app_id)?.name || w.app_id || "ventana";
            apps.set(name, (apps.get(name) ?? 0) + 1);
        }
        if (apps.size) {
            const names = Array.from(apps, ([name, n]) => n > 1 ? name + " ×" + n : name);
            const extra = names.length > 6 ? " y " + (names.length - 6) + " más" : "";
            rows.push({text: "ventanas: " + names.slice(0, 6).join(", ") + extra, critical: false});
        }
        return rows;
    }
}
