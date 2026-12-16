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

    // ---------- dispositivos (Ajustes > Pantalla y audio) ----------
    // Nodos de audio "de hardware": ni flujos de apps (isStream) ni sin audio.
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    function label(n): string {
        return n ? (n.nickname || n.description || n.name) : "—";
    }
    // Las propiedades de aplicación y el volumen se actualizan mientras el mezclador está abierto.
    readonly property var streams: Panels.current === "mixer"
        ? Pipewire.nodes.values.filter(n => n.audio && n.type === PwNodeType.AudioOutStream) : []
    readonly property var apps: {
        const groups = new Map();
        for (const node of streams) {
            if (!node.ready) continue;
            const props = node.properties || {};
            const binary = props["application.process.binary"] || "";
            const key = props["application.id"] || binary || props["application.name"] || node.name;
            const name = DesktopEntries.byId(key)?.name || (binary && DesktopEntries.byId(binary)?.name)
                || props["application.name"] || binary || label(node);
            if (!groups.has(key)) groups.set(key, {key, name, nodes: []});
            groups.get(key).nodes.push(node);
        }
        return Array.from(groups.values()).sort((a, b) => a.name.localeCompare(b.name));
    }

    // Nombre corto según el tipo de salida (como el mockup). Si dos quedan con
    // el mismo nombre, se les agrega el del dispositivo.
    readonly property var phonesPattern: /headphone|headset|auricular|aud[ií]fono|earbud/i
    function outputKind(node, portName: string): string {
        const info = AudioPorts.bySink[node.name];
        const port = info?.ports.find(p => p.name === portName);
        const route = [portName, port?.type, port?.description].join(" ");
        const device = [info?.form, node.name, label(node)].join(" ");
        if (phonesPattern.test(route)) return "Audífonos";
        if (/hdmi|displayport/i.test(route + " " + node.name)) return "HDMI";
        if (/speaker|lineout/i.test(route)) return "Parlantes";
        if (phonesPattern.test(device)) return "Audífonos";
        if (/iec958|spdif/i.test(route + " " + node.name)) return "Digital";
        return "Parlantes";
    }
    readonly property var outputs: {
        const options = [];
        for (const node of sinks) {
            const ports = AudioPorts.bySink[node.name]?.ports ?? [];
            for (const port of ports.length ? ports.map(p => p.name) : [""])
                options.push({node, port, kind: outputKind(node, port)});
        }
        const count = {};
        for (const o of options) count[o.kind] = (count[o.kind] ?? 0) + 1;
        return options.map(o => Object.assign(o, {name: count[o.kind] > 1 ? o.kind + " · " + label(o.node) : o.kind}));
    }
    function selected(option): bool {
        return !!sink && option.node === sink && (!option.port || AudioPorts.bySink[sink.name]?.active === option.port);
    }
    function selectOutput(option) {
        if (!sinks.includes(option.node)) return;
        if (option.port)
            Quickshell.execDetached(["pactl", "set-sink-port", option.node.name, option.port]);
        Pipewire.preferredDefaultAudioSink = option.node;
    }
    readonly property bool headphones: {
        if (!sink) return false;
        const info = AudioPorts.bySink[sink.name];
        const port = info?.ports.find(p => p.name === info.active);
        const route = [info?.active, port?.type, port?.description].join(" ");
        const phones = /headphone|headset|auricular|aud[ií]fono|earbud/i;
        if (phones.test(route)) return true;
        if (/speaker|lineout|hdmi/i.test(route)) return false;
        return phones.test([info?.form, sink.properties?.["device.form-factor"], sink.properties?.["device.form_factor"], sink.name, label(sink)].join(" "));
    }
    readonly property string speakerIcon: muted || volume <= 0 ? "volume-mute"
        : headphones ? "headphones" : volume < 0.4 ? "volume-low" : "volume"

    // Pasa al siguiente dispositivo de la lista (como los botones del mockup).
    function nextSink() {
        if (sinks.length > 1)
            Pipewire.preferredDefaultAudioSink = sinks[(sinks.indexOf(sink) + 1) % sinks.length];
    }
    function nextSource() {
        if (sources.length > 1)
            Pipewire.preferredDefaultAudioSource = sources[(sources.indexOf(source) + 1) % sources.length];
    }

    PwObjectTracker {
        objects: [root.sink, root.source].filter(Boolean).concat(root.streams)
    }
}
