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
// IPC: qs ipc -p ~/proyectos/niri-shell call game toggle

Singleton {
    id: root

    property bool active: false

    function set(on: bool) {
        if (on === active)
            return;
        active = on;
        if (on)
            Vram.unload();
    }
    function toggle() {
        set(!active);
    }

    IpcHandler {
        target: "game"
        function toggle(): string {
            root.toggle();
            return root.active ? "modo juego: sí" : "modo juego: no";
        }
    }
}
