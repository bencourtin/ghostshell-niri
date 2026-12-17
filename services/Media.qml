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
//   Media.players  lista completa (sin playerctld).
//   Media.selected el que muestra el dashboard: el elegido a mano en la
//                  pestaña Media (selectedId) o, si no, el activo, o el primero.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // playerctld solo reexpone a otro reproductor: saldría duplicado.
    readonly property var players: Mpris.players.values.filter(p => !isProxy(p) && !isPreview(p))
    function isProxy(p): bool {
        return p.dbusName === "org.mpris.MediaPlayer2.playerctld";
    }
    // Vista previa de YouTube (al pasar el puntero por una miniatura): Firefox
    // la anuncia como si fuera una canción, pero la URL es la de la portada,
    // búsqueda, canal... y no la de un video. Un título que ya sonó en su
    // página se acepta igual, para no perder el minirreproductor.
    property var watched: ({})
    function url(p): string {
        return String(p.metadata["xesam:url"] ?? "");
    }
    function isVideoPage(u: string): bool {
        return !/^https?:\/\/(www\.|m\.)?youtube\.com\//.test(u) || /youtube\.com\/(watch|shorts|live|embed)\b/.test(u);
    }
    function isPreview(p): bool {
        return !isVideoPage(url(p)) && !watched[p.trackTitle];
    }
    function remember(p) {
        if (p.trackTitle && /youtube\.com\/(watch|shorts|live)\b/.test(url(p)) && !watched[p.trackTitle])
            watched = Object.assign({}, watched, {[p.trackTitle]: true});
    }

    // dbusName del último reproductor que pasó a "reproduciendo".
    property string lastStarted: ""

    readonly property MprisPlayer active: {
        const playing = players.filter(p => p.isPlaying);
        if (playing.length === 0)
            return null;
        // El elegido a mano manda mientras suene (como el mockup).
        return playing.find(p => p.dbusName === selectedId) ?? playing.find(p => p.dbusName === lastStarted) ?? playing[0];
    }

    property string selectedId: ""
    readonly property MprisPlayer selected: players.find(p => p.dbusName === selectedId) ?? active ?? players[0] ?? null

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
            Component.onCompleted: root.remember(modelData)
            function onMetadataChanged() {
                root.remember(modelData);
            }
            function onIsPlayingChanged() {
                if (modelData.isPlaying && !root.isProxy(modelData))
                    root.lastStarted = modelData.dbusName;
            }
        }
    }
}
