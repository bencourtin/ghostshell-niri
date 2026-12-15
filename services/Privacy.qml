pragma Singleton
// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Privacy: quién está usando el micrófono, la cámara o la pantalla.
//
//   micrófono  enlaces activos de PipeWire desde una entrada de audio hacia un
//              programa (el monitor de los altavoces, p. ej. cava, no cuenta)
//   pantalla   las transmisiones que informa niri (Niri.casts)
//   cámara     scripts/privacy.py: quién tiene abierto /dev/video*

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var links: Pipewire.linkGroups.values
    // El estado de un enlace y las propiedades de un nodo solo son válidos si se siguen.
    PwObjectTracker {
        objects: root.links.concat(root.links.map(g => g.target).filter(n => n))
    }

    function appName(node): string {
        const p = node?.properties ?? {};
        return p["application.name"] || p["application.process.binary"] || node?.description || node?.name || "una aplicación";
    }
    function unique(list: var): string {
        return Array.from(new Set(list)).join(", ");
    }

    readonly property var micApps: links.filter(g => g.state === PwLinkState.Active
            && g.source && g.target && g.target.type === PwNodeType.AudioInStream
            && !g.source.isStream && !g.source.isSink
            // Los medidores de nivel (pavucontrol) escuchan sin grabar.
            && (g.target.properties ?? {})["stream.monitor"] !== "true")
        .map(g => appName(g.target))
    readonly property var casts: Niri.casts.filter(c => c.is_active)
    property var cameraApps: []

    // `casting`: se está compartiendo, se muestre o no el indicador.
    readonly property bool casting: casts.length > 0
    readonly property bool mic: micApps.length > 0 && Prefs.value("pr.mic")
    readonly property bool camera: cameraApps.length > 0 && Prefs.value("pr.cam")
    readonly property bool screen: (casting || Capture.replaying) && Prefs.value("pr.scr")
    readonly property bool active: mic || camera || screen

    // Quién recibe la transmisión: el programa enlazado al nodo que publica niri.
    function castApp(cast): string {
        const link = links.find(g => g.source && g.source.id === cast.pw_node_id);
        if (link)
            return appName(link.target);
        return cast.kind === "WlrScreencopy" ? "captura directa (wlroots)" : "una aplicación";
    }
    // La repetición graba sin pasar por niri: se añade a mano.
    readonly property string screenApps: unique(casts.map(c => castApp(c))
        .concat(Capture.replaying ? ["repetición (30 s)"] : []))

    // Cortar: niri solo puede detener las transmisiones de PipeWire.
    readonly property bool canStopScreen: Capture.replaying || casts.some(c => c.kind === "PipeWire")
    function stopScreen() {
        if (Capture.replaying)
            Capture.toggleReplay();
        for (const id of new Set(casts.filter(c => c.kind === "PipeWire").map(c => c.session_id)))
            Niri.action("stop-cast", "--session-id", id);
    }

    // Alto de la vista en la isla (lo fija PrivacyView).
    property real viewHeight: 200

    Process {
        id: camera_
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "/usr/bin/python3", "-I", Quickshell.shellPath("scripts/privacy.py")]
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.cameraApps = JSON.parse(line);
                } catch (e) {
                    root.cameraApps = [];
                }
            }
        }
    }
}
