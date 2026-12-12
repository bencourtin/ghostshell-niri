pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Toggles: interruptores del centro de control que no son de otro servicio.
//
//   caffeine     impide que la sesión pase a "inactiva" (idle-inhibit de
//                Wayland). El IdleInhibitor necesita una ventana visible, así
//                que vive en bar/Bar.qml y lee esta propiedad.
//   nightLight   luz nocturna: lanza wlsunset con la pantalla fija en ~4000 K
//                (con -t 4000 -T 4001 el "día" y la "noche" casi coinciden, así
//                que el tono no depende de la hora). Al apagarla se termina el
//                proceso y wlsunset restaura la gama normal.
//
// IPC (para atajos de niri):
//   qs ipc -p ~/proyectos/niri-shell call toggles caffeine
//   qs ipc -p ~/proyectos/niri-shell call toggles nightLight

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool caffeine: false
    property bool nightLight: false
    readonly property int nightTemp: 4000

    IpcHandler {
        target: "toggles"
        function caffeine(): string {
            root.caffeine = !root.caffeine;
            return root.caffeine ? "activa" : "inactiva";
        }
        function nightLight(): string {
            root.nightLight = !root.nightLight;
            return root.nightLight ? "sí" : "no";
        }
    }

    // Ajustes > Pantalla y audio > Luz nocturna "al atardecer": wlsunset con la
    // ubicación de casa calcula el atardecer y cambia solo (siempre corriendo).
    readonly property bool auto: Config.screen.nightAuto
    Process {
        running: root.nightLight || root.auto
        command: root.auto ? ["wlsunset", "-t", String(root.nightTemp), "-l", String(Config.weather.latitude), "-L", String(Config.weather.longitude)] : ["wlsunset", "-t", String(root.nightTemp), "-T", String(root.nightTemp + 1)]
        onExited: code => {
            // Si wlsunset falla (p. ej. otro programa controla la gama), apagar el interruptor.
            if (root.nightLight && code !== 0) {
                console.warn("Toggles: wlsunset terminó con código", code);
                root.nightLight = false;
            }
        }
    }
}
