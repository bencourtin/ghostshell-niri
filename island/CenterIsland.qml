// CenterIsland: la "isla dinámica" del centro de la barra.
//
// Su tamaño y contenido dependen de IslandState.state (ver ese archivo):
//   idle    reproduciendo / reloj       clic: abre el dashboard
//   dash    dashboard con 4 pestañas    clic fuera o Esc: cierra
//   vol     volumen                     (solo informa)
//   media   canción nueva               clic: dashboard, pestaña Media
//   serial  puerto serie conectado      botones: monitor serie y copiar ruta
//   port    puerto nuevo en la LAN      botones: ver puertos y cerrar
//
// El "morph": ancho, alto y radio animan con la curva con rebote del mockup
// (0,55 s) y el contenido nuevo entra con un
// fundido corto. Todo vive dentro de la ventana de la barra.

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

Item {
    id: root

    property string output
    // Mezclador, modo juego y VRAM: se abren en la isla de este monitor.
    readonly property bool viewOpen: Panels.islandViews.includes(Panels.current) && (!Panels.output || Panels.output === output)
    readonly property string state_: viewOpen ? Panels.current : IslandState.state
    readonly property var size: IslandState.sizes[state_]

    // Qué muestra la isla en reposo.
    readonly property string rest: Focus.active ? "focus"
        : Config.verticalBar ? "clock"
        : Prefs.value("nt.isl") && (Toasts.count > 0 || (Notifs.dnd && Toasts.held > 0)) ? "alert"
        : IslandState.showsMedia ? "media"
        : Hsk.resting ? "hsk"
        : Project.info ? "proj" : "clock"

    implicitWidth: size[0]
    implicitHeight: size[1]
    property real radius: size[2]

    property bool _ready: false
    Component.onCompleted: Qt.callLater(() => _ready = true)
    Behavior on implicitWidth {
        enabled: root._ready
        NumberAnimation {
            duration: 550 * Theme.anim.scale
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }
    Behavior on implicitHeight {
        enabled: root._ready
        NumberAnimation {
            duration: 550 * Theme.anim.scale
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }
    Behavior on radius {
        enabled: root._ready
        NumberAnimation {
            duration: 550 * Theme.anim.scale
            easing.type: Easing.InOutQuad
        }
    }

    Glass {
        anchors.fill: parent
        radius: root.radius
    }

    // Brillo del color del nivel más grave mientras hay avisos.
    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: 26
        visible: root.state_ === "idle" && root.rest === "alert" && Toasts.count > 0
        color: Theme.alpha(Toasts.colorOf(Toasts.worst), 0.45)
        z: -1
    }

    // Clic en la isla (fuera de los botones del contenido).
    MouseArea {
        anchors.fill: parent
        enabled: !root.viewOpen && root.state_ !== "dash" && root.state_ !== "vol" && root.state_ !== "cc" && root.state_ !== "files" && root.state_ !== "rec" && root.state_ !== "serial" && root.state_ !== "port" && !["hsk", "focus", "proj", "fsum"].includes(root.state_)
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        // En reposo, el clic derecho siempre abre el dashboard.
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton && root.state_ !== "idle")
                return;
            switch (root.state_) {
            case "idle":
                if (mouse.button === Qt.LeftButton && ["focus", "hsk", "proj"].includes(root.rest))
                    IslandState.expanded = root.rest;
                else if (mouse.button === Qt.LeftButton && root.rest === "alert")
                    Panels.open("side:info", root.output);
                else
                    IslandState.openDash(IslandState.showsMedia ? "media" : "sum");
                break;
            case "media":
                IslandState.openDash("media");
                break;
            }
        }
    }

    // Arrastrar archivos sobre la isla abre la bandeja; soltarlos los añade.
    DropArea {
        anchors.fill: parent
        z: 2
        keys: ["text/uri-list"]
        onEntered: drag => {
            if (drag.hasUrls)
                IslandState.filesOpen = true;
        }
        onDropped: drop => {
            if (!drop.hasUrls)
                return;
            FileTray.add(drop.urls);
            drop.accept(Qt.CopyAction);
        }
    }

    // Píldora de actualizaciones pendientes, a la izquierda de la isla (encima
    // con la barra vertical). La barra la incluye en su máscara y le reserva sitio.
    readonly property bool hasPill: Updates.pending && state_ === "idle"
    readonly property Item updatePill: pill
    readonly property bool hasDot: state_ === "idle" && ClaudeCode.working.length > 0 && !Config.verticalBar
    readonly property Item claudePill: claude
    readonly property real dotSpace: hasDot ? Theme.size.hit + Theme.size.gap : 0
    // El mismo sitio a cada lado, para que la isla siga centrada entre las alas.
    readonly property real sideSpace: Config.verticalBar ? 0 : Math.max(
        (hasPill ? pill.width + Theme.size.gap : 0) + dotSpace,
        hasPrivacy ? privacy.width + Theme.size.gap : 0)

    // Puntos de privacidad, a la derecha de la isla (debajo con la barra
    // vertical). Se ven mientras la isla es pequeña.
    readonly property bool hasPrivacy: Privacy.active && state_ !== "priv" && size[0] <= 400 && size[1] <= (Config.verticalBar ? 150 : 44)
    readonly property Item privacyPill: privacy
    Item {
        id: privacy
        visible: root.hasPrivacy
        width: Config.verticalBar ? Theme.size.bar : dots.implicitWidth + 28
        height: Theme.size.hit
        x: Config.verticalBar ? (root.width - width) / 2 : root.width + Theme.size.gap
        y: Config.verticalBar ? root.height + 8 : (root.height - height) / 2
        Glass {
            anchors.fill: parent
            radius: height / 2
        }
        Row {
            id: dots
            anchors.centerIn: parent
            spacing: Config.verticalBar ? 3 : 6
            Repeater {
                model: [{on: Privacy.mic, tint: "#e07b00"}, {on: Privacy.camera, tint: "#2e7d32"}, {on: Privacy.screen, tint: "#6a3fb5"}]
                delegate: Rectangle {
                    required property var modelData
                    visible: modelData.on
                    width: 10
                    height: 10
                    radius: 5
                    color: modelData.tint
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Panels.open("priv", root.output)
        }
    }
    Item {
        id: pill
        visible: root.hasPill
        width: Config.verticalBar ? Theme.size.bar : caption.implicitWidth + 36
        height: Theme.size.hit
        x: Config.verticalBar ? (root.width - width) / 2 : -width - Theme.size.gap - root.dotSpace
        y: Config.verticalBar ? -height - 8 : (root.height - height) / 2
        Glass {
            anchors.fill: parent
            radius: height / 2
        }
        Rectangle {
            x: Config.verticalBar ? (parent.width - width - caption.implicitWidth - 5) / 2 : 12
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Theme.warm
        }
        Text {
            id: caption
            x: Config.verticalBar ? (parent.width - implicitWidth + 13) / 2 : 26
            anchors.verticalCenter: parent.verticalCenter
            text: Updates.count
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Panels.open("updates", root.output)
        }
    }

    // Punto mientras Claude Code trabaja, en su propia isla redonda: clic = ver
    // qué hace. La barra la incluye en su máscara, como las otras píldoras.
    Item {
        id: claude
        z: 1
        visible: root.hasDot
        width: Theme.size.hit
        height: Theme.size.hit
        x: -width - Theme.size.gap
        y: (root.height - height) / 2
        Glass {
            anchors.fill: parent
            radius: height / 2
        }
        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: 10
            radius: 5
            color: Theme.warm
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: ClaudeCode.show("work", ClaudeCode.working[0], 8000)
        }
    }

    // Recorte con la forma de la isla: el contenido no se sale mientras anima.
    ClippingRectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"

        Loader {
            id: view
            // El contenido se dibuja con el tamaño final, no el animado:
            // así no se reacomoda en cada cuadro del morph.
            width: root.size[0]
            height: root.size[1]
            sourceComponent: {
                switch (root.state_) {
                case "dash":
                    return dashComp;
                case "mixer":
                    return mixerComp;
                case "game":
                    return gameComp;
                case "vram":
                    return vramComp;
                case "updates":
                    return updatesComp;
                case "priv":
                    return privComp;
                case "vol":
                    return volComp;
                case "media":
                    return mediaComp;
                case "serial":
                case "board":
                    return boardComp;
                case "port":
                    return portComp;
                case "cc":
                    return ccComp;
                case "files":
                    return filesComp;
                case "rec":
                    return recComp;
                case "hsk":
                    return hskComp;
                case "focus":
                    return focusComp;
                case "proj":
                    return projComp;
                case "fsum":
                    return fsumComp;
                default:
                    return {alert: alertBarComp, focus: focusBarComp, media: playingComp, hsk: hskBarComp, proj: projBarComp}[root.rest] ?? clockComp;
                }
            }
            onLoaded: {
                enter.restart();
                // El reposo no se escalona; el dashboard lo hace por pestaña.
                if (root.state_ !== "idle" && root.state_ !== "dash")
                    Motion.stagger(item);
            }
        }
    }

    // Entrada del contenido (".in" del mockup): opacidad, 4 px y 97 %.
    ParallelAnimation {
        id: enter
        NumberAnimation {
            target: view.item
            property: "opacity"
            from: 0
            to: 1
            duration: Theme.anim.enter
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: view.item
            property: "y"
            from: 4
            to: 0
            duration: Theme.anim.enter
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: view.item
            property: "scale"
            from: 0.97
            to: 1
            duration: Theme.anim.enter
            easing.type: Easing.OutCubic
        }
    }

    Component {
        id: clockComp
        IdleClock {}
    }
    Component {
        id: playingComp
        IdlePlaying {}
    }
    Component {
        id: dashComp
        Dashboard {}
    }
    Component { id: alertBarComp; AlertBar {} }
    Component { id: mixerComp; MixerView {} }
    Component { id: gameComp; GameView {} }
    Component { id: ccComp; ClaudeView {} }
    Component { id: filesComp; FilesView { output: root.output } }
    Component { id: vramComp; VramView {} }
    Component { id: recComp; RecView {} }
    Component { id: updatesComp; UpdatesView {} }
    Component { id: privComp; PrivacyView {} }
    Component {
        id: volComp
        VolumeView {}
    }
    Component {
        id: mediaComp
        MediaView {}
    }
    Component { id: boardComp; BoardView {} }
    Component { id: portComp; PortView {} }
    Component { id: hskComp; HskView {} }
    Component { id: hskBarComp; HskBar {} }
    Component { id: focusComp; FocusView {} }
    Component { id: focusBarComp; FocusBar {} }
    Component { id: fsumComp; FocusEnd {} }
    Component { id: projComp; ProjectView {} }
    Component { id: projBarComp; ProjectBar {} }
}
