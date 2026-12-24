import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.components

// LauncherWindow: la ventana del lanzador (Super+D).
//
// Se crea una vez con el shell y queda oculta: abrir solo la hace visible, sin
// construir nada. Oculta no tiene superficie ni animaciones, así que no gasta.
// Va aparte de PanelLayer porque aquella se crea y destruye con cada panel.
//
// Se mide a sí misma: Launcher.openMs (abrir -> primer cuadro) y Launcher.keyMs
// (tecla -> cuadro pintado). Ver `qs ipc call launcher stats`.

PanelWindow {
    id: win

    readonly property bool open: Panels.current === "launcher"
    property bool shown: false
    property real openedAt: 0
    property real typedAt: 0
    property int prepMs: 0

    screen: Quickshell.screens[0]
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Normal     // empieza justo bajo la barra
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niri-shell-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    visible: shown

    BackgroundEffect.blurRegion: Region {
        Region { item: Theme.blurOn && win.shown ? card : null; radius: card.radius }
    }

    onOpenChanged: {
        leave.stop();
        enter.stop();
        if (open) {
            openedAt = Date.now();
            const target = Quickshell.screens.find(s => s.name === Panels.output);
            if (target && target !== screen)
                screen = target;
            Launcher.begin();
            card.focusSearch();
            const still = Launcher.reduced;
            stage.opacity = still ? 1 : 0;
            stage.scale = still ? 1 : 0.94;
            slide.y = still ? 0 : -18;
            shown = true;
            prepMs = Date.now() - openedAt;
            if (!still)
                enter.start();
        } else {
            Launcher.finish();
            if (Launcher.reduced)
                shown = false;
            else
                leave.start();
        }
    }

    Connections {
        target: stage.Window.window
        enabled: win.shown
        function onFrameSwapped() {
            const now = Date.now();
            if (win.openedAt) {
                Launcher.openMs = now - win.openedAt;
                console.info("lanzador: primer cuadro en", Launcher.openMs, "ms · preparar", win.prepMs, "ms");
                win.openedAt = 0;
            }
            if (win.typedAt) {
                Launcher.painted(now - win.typedAt);
                win.typedAt = 0;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.04, 0.03, 0.06, 0.3)
        opacity: stage.opacity
    }
    MouseArea {
        anchors.fill: parent
        onClicked: Panels.close()
    }

    // Solo opacidad y transform: nada de animar tamaños ni desenfoques.
    Item {
        id: stage
        width: Math.min(860, win.width - 24)
        height: Math.min(card.wanted, win.height - 20)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Config.barEdge === "bottom" ? win.height - height - 10 : 10
        transformOrigin: Config.barEdge === "bottom" ? Item.Bottom : Item.Top
        transform: Translate { id: slide }

        // Halo que respira detrás de la isla.
        RectangularShadow {
            id: glow
            anchors.fill: parent
            anchors.margins: 40
            radius: 120
            blur: 90
            color: Theme.alpha(Theme.accent, 0.45)
            SequentialAnimation {
                running: win.shown && !Launcher.reduced
                loops: Animation.Infinite
                onRunningChanged: if (!running) glow.opacity = 0.6
                NumberAnimation { target: glow; property: "opacity"; from: 0.5; to: 0.85; duration: 2500; easing.type: Easing.InOutSine }
                NumberAnimation { target: glow; property: "opacity"; from: 0.85; to: 0.5; duration: 2500; easing.type: Easing.InOutSine }
            }
        }
        LauncherCard {
            id: card
            anchors.fill: parent
            live: win.shown && !Launcher.reduced
            onTyped: win.typedAt = win.typedAt || Date.now()
        }
    }

    ParallelAnimation {
        id: enter
        NumberAnimation { target: stage; property: "opacity"; to: 1; duration: Theme.anim.fast }
        NumberAnimation { target: stage; property: "scale"; to: 1; duration: 420 * Theme.anim.scale; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
        NumberAnimation { target: slide; property: "y"; to: 0; duration: 420 * Theme.anim.scale; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
    }
    SequentialAnimation {
        id: leave
        ParallelAnimation {
            NumberAnimation { target: stage; property: "opacity"; to: 0; duration: 110 }
            NumberAnimation { target: slide; property: "y"; to: -10; duration: 110 }
        }
        ScriptAction { script: win.shown = false }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { Panels.toggle("launcher", ""); }
        function open(): void { Panels.open("launcher", ""); }
        function close(): void { if (win.open) Panels.close(); }
        // Abre con algo ya escrito: útil para atajos ("w ", "c ", "p ").
        function search(text: string): void {
            if (!win.open)
                Panels.open("launcher", "");
            card.put(text);
        }
        // Tiempos medidos desde que arrancó el shell.
        function stats(): string { return Launcher.stats(); }
    }
}
