pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Audio: salida y entrada por defecto de PipeWire (volumen y silencio).
//
// Pipewire.defaultAudioSink es el nodo de salida actual. Sus propiedades de
// audio (volume, muted) solo se mantienen al día si el nodo está "rastreado":
// eso hace PwObjectTracker. Sin él, volume se queda en 0.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0      // 0..1 (puede pasar de 1)
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int percent: Math.round(volume * 100)

    function setVolume(v: real) {
        if (sink?.audio)
            sink.audio.volume = Math.max(0, Math.min(1, v));
    }
    function step(delta: real) {
        setVolume(volume + delta);
    }
    function toggleMute() {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    // ---------- micrófono (entrada por defecto) ----------
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micReady: source?.audio !== undefined && source?.audio !== null
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property int micPercent: Math.round(micVolume * 100)

    function setMicVolume(v: real) {
        if (source?.audio)
            source.audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMicMute() {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }

    PwObjectTracker {
        objects: [root.sink, root.source]
    }
}
