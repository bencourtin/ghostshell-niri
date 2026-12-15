pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Profiles: preparar el equipo para una tarea de un solo clic.
//
//   normal        detiene Docker y desactiva el modo juego
//   dev           inicia Docker
//   elec          desactiva el modo juego y abre el monitor serie
//   play          detiene Docker, activa el modo juego y usa los audífonos
//
// Antes de detener Docker con contenedores en marcha pide repetir el clic.
// Detener o iniciar Docker pide la contraseña (polkit). wt-netwatch no se toca.

Singleton {
    id: root

    // El perfil Electrónica solo existe con el módulo activado.
    readonly property var list: all.filter(p => p.id !== "elec" || Config.electronics.enabled)
    readonly property var all: [
        {id: "normal", name: "Normal", desc: "Detiene Docker, sin modo juego"},
        {id: "dev", name: "Programar", desc: "Inicia Docker"},
        {id: "elec", name: "Electrónica", desc: "Monitor serie de la placa"},
        {id: "play", name: "Jugar", desc: "Detiene Docker, modo juego y audífonos"}
    ]
    property string current: ""
    property string asking: ""     // perfil que espera confirmación
    property string note: ""
    property string _target: ""

    signal needsConfirm

    function request(id: string) {
        if (!list.some(p => p.id === id))
            return;
        if (asking === id) {
            asking = "";
            run(id);
            return;
        }
        asking = "";
        note = "";
        if (id !== "normal" && id !== "play") {
            run(id);
            return;
        }
        // Solo consultar Docker si ya está activo: preguntar con el socket en
        // pie lo arrancaría.
        _target = id;
        if (!active.running)
            active.running = true;
    }

    Process {
        id: active
        command: ["systemctl", "is-active", "--quiet", "docker.service"]
        onExited: code => {
            if (code === 0)
                containers.running = true;
            else
                root.run(root._target);
        }
    }
    Process {
        id: containers
        command: ["timeout", "3", "docker", "ps", "-q"]
        stdout: StdioCollector {
            id: ids
        }
        onExited: code => {
            const n = ids.text.split("\n").filter(l => l !== "").length;
            // Si no se pudo preguntar, también se confirma.
            if (n === 0 && code === 0) {
                root.run(root._target);
                return;
            }
            root.asking = root._target;
            root.note = (n ? n + (n === 1 ? " contenedor" : " contenedores") + " en marcha" : "No pude consultar Docker") + ": pulsa otra vez para detenerlo";
            forget.restart();
            root.needsConfirm();
        }
    }
    Timer {
        id: forget
        interval: 8000
        onTriggered: {
            root.asking = "";
            root.note = "";
        }
    }

    // Detener el socket también: si no, el siguiente comando lo reactiva. Solo
    // se actúa si hace falta, para no pedir la contraseña en balde.
    property bool _wantOn: false
    function docker(on: bool) {
        _wantOn = on;
        state.command = ["systemctl", "is-active", "--quiet", "docker.service"].concat(on ? [] : ["docker.socket"]);
        state.running = true;
    }
    Process {
        id: state
        onExited: code => {
            const active = code === 0;
            if (root._wantOn && !active)
                Quickshell.execDetached(["systemctl", "start", "docker.service"]);
            else if (!root._wantOn && active)
                Quickshell.execDetached(["systemctl", "stop", "docker.socket", "docker.service"]);
        }
    }

    function run(id: string) {
        current = id;
        const done = [];
        switch (id) {
        case "normal":
            docker(false);
            GameMode.set(false);
            done.push("Docker detenido", "modo juego desactivado");
            break;
        case "dev":
            docker(true);
            done.push("Docker en marcha");
            break;
        case "elec":
            GameMode.set(false);
            if (DevInfo.serial.length) {
                const dev = DevInfo.serial[0];
                Quickshell.execDetached(["alacritty", "--title", "Monitor serie", "-e", "python3", Quickshell.shellDir + "/scripts/serial-monitor.py", dev, String(Config.dashboard.serialBaud)]);
                done.push("monitor en " + dev);
            } else {
                done.push("no hay ninguna placa conectada");
            }
            break;
        case "play": {
            docker(false);
            GameMode.set(true);
            const phones = Audio.outputs.find(o => o.kind === "Audífonos");
            if (phones)
                Audio.selectOutput(phones);
            done.push("Docker detenido", "modo juego", phones ? "audífonos" : "sin audífonos conectados");
            break;
        }
        }
        note = done.join(" · ");
    }
}
