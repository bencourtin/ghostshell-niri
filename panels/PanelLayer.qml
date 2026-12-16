// PanelLayer: ventana que muestra el panel abierto en un monitor.
//
//   right  tarjeta a la derecha: centro de control o menú de apagado
//   side   panel lateral izquierdo: Avisos / Apps / Clima
//   dash   el dashboard vive en la isla de la barra; aquí solo se atrapan
//          los clics de fuera (para cerrarlo) y el teclado (Esc, ←/→)
//
// Por qué una ventana de pantalla completa y no un PopupWindow:
//   un popup con captura (grabFocus) solo se puede abrir justo después de un
//   clic real; desde un atajo de teclado o IPC el compositor lo rechaza. Una
//   capa "overlay" transparente que cubre la pantalla funciona en ambos casos:
//     * clic fuera del panel -> cerrar
//     * Esc                  -> cerrar
//   La ventana solo existe mientras hay un panel abierto (o animando el
//   cierre), así que no se queda con el teclado el resto del tiempo.
//
// Con el dashboard, la máscara deja un "hueco" con la forma de la isla
// expandida: los clics ahí atraviesan esta capa y llegan a la barra.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components
import QtQuick.Effects
import qs.side
import qs.settings

PanelWindow {
    id: win

    required property ShellScreen modelData
    screen: modelData

    // ¿Le toca a este monitor?
    readonly property bool active: Panels.current !== "" && Panels.current !== "shot" && (Panels.output === "" || Panels.output === modelData.name)
    readonly property string kind: active ? Panels.kind : ""
    // Último panel derecho mostrado: se conserva mientras se anima el cierre.
    property string rightPanel: ""
    Connections {
        target: Panels
        function onCurrentChanged() {
            if (win.active && Panels.kind === "right")
                win.rightPanel = Panels.current;
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    // Respeta la zona reservada por las barras: la ventana empieza justo
    // debajo de ellas (y=0 aquí = borde inferior de la barra).
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niri-shell-panel"
    // Fijo mientras exista la ventana: cambiar keyboardFocus recrea la superficie.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    visible: active || rightCard.opacity > 0 || sideCard.opacity > 0 || settingsCard.opacity > 0

    // ---------- máscara de entrada ----------
    // La isla expandida (dashboard) mide 560×400 y empieza 16 px bajo el borde
    // de la pantalla; esta ventana empieza en 16 + 44. El hueco va de y=0
    // hasta donde termina la isla.
    readonly property bool bottomBar: Config.barEdge === "bottom"
    readonly property bool rightBar: Config.barEdge === "right"
    function atStart(name: string): bool {
        return Config.barOrder.indexOf(name) < Config.barOrder.indexOf("center");
    }
    readonly property bool islandView: Panels.islandViews.includes(kind)
    readonly property var expandedSize: islandView ? IslandState.sizes[kind] : IslandState.sizes.dash
    readonly property real holeH: expandedSize[1] - Theme.size.bar
    mask: kind === "dash" || islandView ? dashMask : null
    Region {
        id: dashMask
        x: 0
        y: 0
        width: win.width
        height: win.height
        Region {
            x: Config.verticalBar ? (win.rightBar ? win.width - width - 8 : 8) : (win.width - width) / 2
            y: Config.verticalBar ? (win.height - height) / 2 : (win.bottomBar ? win.height - height : 0)
            width: win.expandedSize[0]
            height: Config.verticalBar ? win.expandedSize[1] : win.holeH
            intersection: Intersection.Subtract
        }
    }

    // ---------- desenfoque detrás de los paneles ----------
    BackgroundEffect.blurRegion: Region {
        Region { item: Theme.blurOn && launcher.active ? launcher : null; radius: 28 }
        Region { item: Theme.blurOn && walls.active ? walls : null; radius: 28 }
        Region { item: Theme.blurOn && keys.active ? keys : null; radius: 28 }
        Region { item: Theme.blurOn && clip.active ? clip : null; radius: 28 }
        Region {
            item: Theme.blurOn && rightCard.opacity > 0 ? rightCard : null
            radius: rightCard.radius
        }
        Region {
            item: Theme.blurOn && sideCard.opacity > 0 ? sideCard : null
            radius: sideCard.radius
        }
    }

    // ---------- selector de fondos (abajo, centrado) ----------
    Loader {
        id: walls
        active: win.kind === "walls"
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(900, parent.width - 32)
        height: item ? item.implicitHeight : 0
        y: parent.height - height - (win.bottomBar ? 12 : 24)
        z: 1
        sourceComponent: Component { WallPicker {} }
        onLoaded: {
            item.focusPicker();
            Motion.stagger(item);
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: ["launcher", "keys", "clip"].includes(win.kind)
        color: Qt.rgba(0.08, 0.06, 0.03, 0.38)
    }

    // Clic en cualquier parte fuera de un panel: cerrar.
    MouseArea {
        anchors.fill: parent
        onClicked: Panels.close()
    }

    // Teclado: Esc cierra; en el dashboard, ←/→ cambian de pestaña.
    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Panels.close()
        Keys.onPressed: event => {
            if (win.kind !== "dash")
                return;
            const tabs = ["sum", "media", "perf", "dev"];
            const i = tabs.indexOf(IslandState.dashTab);
            if (event.key === Qt.Key_Right)
                IslandState.dashTab = tabs[(i + 1) % 4];
            else if (event.key === Qt.Key_Left)
                IslandState.dashTab = tabs[(i + 3) % 4];
        }
    }

    // ---------- chuleta de atajos (centrada) ----------
    Loader {
        id: keys
        active: win.kind === "keys"
        anchors.horizontalCenter: parent.horizontalCenter
        y: (parent.height - height) / 2
        width: Math.min(980, parent.width - 32)
        height: Math.min(item ? item.implicitHeight : 0, parent.height - 32)
        sourceComponent: Component { KeysPanel {} }
        onLoaded: {
            item.focusSearch();
            Motion.stagger(item);
        }
    }

    // ---------- historial del portapapeles (centrado) ----------
    Loader {
        id: clip
        active: win.kind === "clip"
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.min(parent.height * 0.14, (parent.height - height) / 2)
        width: Math.min(520, parent.width - 24)
        height: Math.min(item ? item.implicitHeight : 0, parent.height - 24)
        sourceComponent: Component { ClipPanel {} }
        onLoaded: {
            item.focusSearch();
            Motion.stagger(item);
        }
    }

    Loader {
        id: launcher
        active: win.kind === "launcher"
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.min(parent.height * 0.18, (parent.height - height) / 2)
        width: Math.min(640, parent.width - 24)
        height: Math.min(item ? item.implicitHeight : 0, parent.height - 24)
        sourceComponent: Component { LauncherPanel {} }
        onLoaded: {
            item.focusSearch();
            if (Theme.anim.scale > 0)
                launcherPop.restart();
            Motion.stagger(item);
        }
        ParallelAnimation {
            id: launcherPop
            NumberAnimation { target: launcher; property: "scale"; from: 0.86; to: 1; duration: Theme.anim.spring; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            NumberAnimation { target: launcher; property: "opacity"; from: 0; to: 1; duration: Theme.anim.fast }
        }
    }

    // =====================================================================
    // Tarjeta derecha (centro de control / apagado)
    // =====================================================================
    Glass {
        id: rightCard

        readonly property bool on: win.kind === "right"
        readonly property bool isPower: win.rightPanel === "power"
        readonly property bool isGames: win.rightPanel === "games"
        // El menú de juego cae bajo la bandeja, no bajo la isla de sistema.
        readonly property real inset: isGames && !Config.verticalBar && win.atStart("system") === win.atStart("tray") ? 102 : 0
        radius: 24
        // Mockup: right 16, top 68 = 8 px bajo la barra.
        width: isPower || isGames ? 300 : (win.rightPanel === "history" ? 380 : 340)
        height: rightContent.implicitHeight + (isPower ? 24 : (isGames ? 20 : 28))
        x: (Config.verticalBar ? !win.rightBar : win.atStart(isGames ? "tray" : "system")) ? Theme.size.margin + inset : win.width - width - Theme.size.margin - inset
        y: (Config.verticalBar ? !win.atStart("system") : win.bottomBar) ? win.height - height - 8 - offsetY : 8 + offsetY

        // Entrada del mockup (.in): opacidad, 4 px y 97 %.
        property real offsetY: on ? 0 : -10
        opacity: on ? 1 : 0
        visible: opacity > 0
        scale: on ? 1 : 0.86
        transformOrigin: win.bottomBar ? Item.BottomRight : Item.TopRight
        Behavior on opacity {
            NumberAnimation {
                duration: rightCard.on ? Theme.anim.enter : Theme.anim.fast
                easing.type: Easing.OutCubic
            }
        }
        Behavior on offsetY {
            NumberAnimation {
                duration: Theme.anim.spring
                easing.type: Easing.OutBack
                easing.overshoot: 1.6
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.spring
                easing.type: Easing.OutBack
                easing.overshoot: 1.6
            }
        }
        // Al pasar de centro de control a apagado, el tamaño cambia suave.
        Behavior on width {
            enabled: rightCard.opacity > 0.5
            NumberAnimation {
                duration: Theme.anim.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
        Behavior on height {
            enabled: rightCard.opacity > 0.5
            NumberAnimation {
                duration: Theme.anim.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }

        // La tarjeta se traga los clics (si no, llegarían al fondo y cerrarían).
        MouseArea {
            anchors.fill: parent
        }

        Loader {
            id: rightContent
            x: rightCard.isPower ? 12 : (rightCard.isGames ? 10 : 14)
            y: rightCard.isPower ? 12 : (rightCard.isGames ? 10 : 14)
            sourceComponent: ({power: powerComp, control: controlComp, games: gamesComp, history: historyComp})[win.rightPanel] ?? null
        }
    }

    // =====================================================================
    // Panel lateral izquierdo
    // =====================================================================
    Glass {
        id: sideCard

        readonly property bool on: win.kind === "side"
        radius: 24
        // Mockup: left 16, top 70 (= 10 bajo la barra), bottom 80, ancho 360.
        width: 360
        x: (Config.verticalBar ? !win.rightBar : win.atStart("apps")) ? Theme.size.margin + offsetX : win.width - width - Theme.size.margin - offsetX
        y: win.bottomBar ? 80 : 10
        height: win.height - 10 - 80

        property real offsetX: on ? 0 : -40
        opacity: on ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: sideCard.on ? Theme.anim.enter : Theme.anim.fast
                easing.type: Easing.OutCubic
            }
        }
        Behavior on offsetX {
            NumberAnimation {
                duration: Theme.anim.spring
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        // Se crea al abrir y se mantiene mientras se ve (para la animación de cierre).
        Loader {
            anchors.fill: parent
            anchors.margins: 10
            active: sideCard.visible
            sourceComponent: Component {
                SidePanel {}
            }
        }
    }

    // =====================================================================
    // Ventana de Ajustes (centrada, opaca: es un diálogo, no vidrio)
    // =====================================================================
    Item {
        id: settingsCard

        readonly property bool on: win.kind === "settings"
        width: Math.min(960, win.width - 2 * Theme.size.margin)
        height: Math.min(744, win.height - 32)
        x: (win.width - width) / 2
        y: 16 + offsetY

        property real offsetY: on ? 0 : -6
        opacity: on ? 1 : 0
        visible: opacity > 0
        scale: on ? 1 : 0.98
        Behavior on opacity {
            NumberAnimation {
                duration: settingsCard.on ? Theme.anim.enter : Theme.anim.fast
                easing.type: Easing.OutCubic
            }
        }
        Behavior on offsetY {
            NumberAnimation {
                duration: Theme.anim.enter
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.enter
                easing.type: Easing.OutCubic
            }
        }

        // Sombra grande del mockup (0 24px 60px negro al 50 %).
        RectangularShadow {
            anchors.fill: settingsBg
            radius: settingsBg.radius
            offset.y: 24
            blur: 60
            color: Qt.rgba(0, 0, 0, 0.5)
        }
        Rectangle {
            id: settingsBg
            anchors.fill: parent
            radius: 24
            color: Theme.surface
            border.width: 1
            border.color: Theme.alpha(Theme.overlay, 0.14)
            clip: true
            MouseArea {
                anchors.fill: parent
            }
            Loader {
                anchors.fill: parent
                active: settingsCard.visible
                sourceComponent: Component {
                    SettingsWindow {}
                }
            }
        }
    }

    Component {
        id: controlComp
        ControlCenter {}
    }
    Component {
        id: gamesComp
        GameMenu {}
    }
    Component {
        id: historyComp
        HistoryPanel {}
    }
    Component {
        id: powerComp
        PowerMenu {}
    }
}
