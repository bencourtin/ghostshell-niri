pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Idle: bloqueo y suspensión por inactividad (Ajustes > Pantalla y audio).
//
// IdleMonitor usa el protocolo ext-idle-notify de Wayland: niri avisa cuando
// pasan N segundos sin teclado ni mouse. respectInhibitors = true hace que
// respete los inhibidores (la Cafeína del centro de control, un video en
// pantalla completa que lo pida...), así no bloquea mientras están activos.
//
//   Config.screen.lockAfter     minutos hasta bloquear (0 = nunca)
//   Config.screen.suspendAfter  minutos hasta suspender (0 = nunca); antes
//                               de suspender se bloquea

Singleton {
    id: root

    function lock() {
        Quickshell.execDetached(["qs", "-c", "lock", "-n"]);
    }

    IdleMonitor {
        enabled: Prefs.value("pw.off") !== "nunca"
        timeout: (parseInt(Prefs.value("pw.off")) || 10) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle)
            Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"])
    }

    IdleMonitor {
        enabled: Config.screen.lockAfter > 0
        timeout: Config.screen.lockAfter * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle)
            root.lock()
    }

    IdleMonitor {
        enabled: Config.screen.suspendAfter > 0
        timeout: Config.screen.suspendAfter * 60
        respectInhibitors: true
        onIsIdleChanged: {
            if (!isIdle || (!Prefs.value("pw.sg") && GameMode.active))
                return;
            root.lock();
            // Comando fijo (sin datos de fuera): `sh -c` es seguro aquí.
            Quickshell.execDetached(["sh", "-c", "sleep 1 && systemctl suspend"]);
        }
    }
}
