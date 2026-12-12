pragma Singleton
// ^ Primera línea a propósito (ver la nota en Config.qml).

// Media: qué reproductor MPRIS mostrar.
//
// Quickshell.Services.Mpris ya expone todos los reproductores (Spotify,
// Firefox, mpv...) en Mpris.players. Aquí solo elegimos uno:
//
//   Media.active   el que está sonando (si hay varios, el último que empezó);
//                  null si ninguno suena. La isla central lo usa para decidir
//                  entre "reproduciendo" y el reloj, igual que el mockup.
//   Media.players  lista completa (para cambiar de reproductor en el hito 4).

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
