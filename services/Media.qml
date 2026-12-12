pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Media: qué reproductor MPRIS mostrar.
//
// Quickshell.Services.Mpris ya expone todos los reproductores (Spotify,
// Firefox, mpv...) en Mpris.players. Aquí solo elegimos uno:
//
//   Media.active   el que está sonando (si hay varios, el último que empezó);
//                  null si ninguno suena. La isla central lo usa para decidir
//                  entre "reproduciendo" y el reloj, igual que el mockup.
//   Media.players  lista completa.
//   Media.selected el que muestra el dashboard: el elegido a mano en la
//                  pestaña Media (selectedId) o, si no, el activo, o el primero.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property var players: Mpris.players.values
    // id único del último reproductor que pasó a "reproduciendo".
    property string lastStarted: ""

    readonly property MprisPlayer active: {
        const playing = players.filter(p => p.isPlaying);
        if (playing.length === 0)
            return null;
        return playing.find(p => p.uniqueId === lastStarted) ?? playing[0];
    }

    property string selectedId: ""
    readonly property MprisPlayer selected: players.find(p => p.uniqueId === selectedId) ?? active ?? players[0] ?? null

    // "1:38" a partir de segundos.
    function fmt(sec: real): string {
        if (!isFinite(sec) || sec < 0)
            return "0:00";
        const s = Math.floor(sec);
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60;
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(r).padStart(2, "0");
    }

    // Recordar quién empezó a sonar más recientemente.
    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property MprisPlayer modelData
            target: modelData
            function onIsPlayingChanged() {
                if (modelData.isPlaying)
                    root.lastStarted = modelData.uniqueId;
            }
        }
    }
}
