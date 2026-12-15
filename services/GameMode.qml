pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// GameMode: mientras está activo el shell se hace a un lado.
//
//   desenfoque apagado   (Theme.blur)
//   animaciones apagadas (Theme.anim.scale)
//   avisos silenciados   (Notifs.dnd; los críticos sí se muestran)
//   modelos descargados  (Ollama, keep_alive: 0, para liberar VRAM)
//
// No cambia tus ajustes guardados: al desactivarlo (o al reiniciar el shell)
// todo vuelve a como estaba. Los modelos no se vuelven a cargar solos.
//
// Se apaga solo cuando se cierra el juego: Steam envuelve cada juego (nativo o
// Proton) en un proceso "reaper SteamLaunch AppId=N" que vive mientras el juego
// o su lanzador sigan abiertos. Se consulta cada 5 s, solo con el modo activo:
//   * hubo un juego y ya no hay ninguno (dos consultas seguidas) -> apagar
//   * se lanzó desde el menú y no apareció en 5 minutos           -> apagar
//   * se activó a mano y nunca hubo juego                        -> se queda
//
// IPC: qs ipc -p ~/proyectos/niri-shell call game toggle

Singleton {
    id: root

    property bool active: false
    property bool seenGame: false     // hubo un juego desde que se activó
    property int misses: 0

    function set(on: bool) {
        if (on === active)
            return;
        seenGame = false;
        misses = 0;
        waiting.stop();
        active = on;
        if (on && Prefs.value("pw.vram"))
            Vram.unload();
    }
    // Lanzado desde el menú: se espera al juego un rato.
    function expectGame() {
        set(true);
        if (!seenGame)
            waiting.restart();
    }
    // Apagado a mano con un juego abierto: no volver a encenderlo solo.
    property bool dismissed: false
    function toggle() {
        dismissed = active;
        set(!active);
    }

    // pgrep: 0 = hay un juego abierto, 1 = ninguno. Sin shell.
    Process {
        id: probe
        command: ["pgrep", "-f", "^[^ ]*/reaper SteamLaunch AppId=[0-9]+|^[^ ]*gamescope( |$)"]
        onExited: code => {
            if (!root.active)
                return;
            if (code === 0) {
                root.seenGame = true;
                root.misses = 0;
                waiting.stop();
            } else if (code === 1 && root.seenGame && ++root.misses >= (Prefs.value("pw.back") === "al instante" ? 1 : 2)) {
                root.set(false);
            }
        }
    }
    Timer {
        running: root.active
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!probe.running)
            probe.running = true
    }
    // Ajustes > Energía y juegos > activar solo al abrir un juego.
    Process {
        id: watch
        command: ["pgrep", "-f", "^[^ ]*/reaper SteamLaunch AppId=[0-9]+|^[^ ]*gamescope( |$)"]
        onExited: code => {
            if (code !== 0)
                root.dismissed = false;
            else if (!root.active && !root.dismissed && Prefs.value("pw.auto")) {
                root.set(true);
                root.seenGame = true;
            }
        }
    }
    Timer {
        running: !root.active && Prefs.value("pw.auto")
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!watch.running)
            watch.running = true
    }

    Timer {
        id: waiting
        interval: 5 * 60 * 1000
        onTriggered: if (!root.seenGame)
            root.set(false)
    }

    IpcHandler {
        target: "game"
        function toggle(): string {
            root.toggle();
            return root.active ? "modo juego: sí" : "modo juego: no";
        }
    }
}
