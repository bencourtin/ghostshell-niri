// PanelLayer: ventana que muestra el panel abierto (centro de control o
// menú de apagado) en un monitor.
//
// Por qué una ventana de pantalla completa y no un PopupWindow:
//   un popup con captura (grabFocus) solo se puede abrir justo después de un
//   clic real; desde un atajo de teclado o IPC el compositor lo rechaza. Una
//   capa "overlay" transparente que cubre la pantalla funciona en ambos casos:
//     * clic fuera de la tarjeta -> cerrar
//     * Esc                      -> cerrar
//   La ventana solo existe mientras hay un panel abierto (o animando el
//   cierre), así que no roba el teclado el resto del tiempo.
//
// La tarjeta pide desenfoque detrás de sí (BackgroundEffect), igual que las islas.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

PanelWindow {
    id: win

    required property ShellScreen modelData
    screen: modelData

    // ¿Le toca a este monitor?
    readonly property bool active: Panels.current !== "" && (Panels.output === "" || Panels.output === modelData.name)
    // Último panel mostrado: se conserva mientras se anima el cierre.
    property string shownPanel: ""
    onActiveChanged: if (active)
        shownPanel = Panels.current
    Connections {
        target: Panels
        function onCurrentChanged() {
            if (win.active)
                win.shownPanel = Panels.current;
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
    // debajo de ellas, así la tarjeta queda bajo la barra aunque haya otra
    // barra encima (y los clics en la barra siguen llegando a la barra).
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niri-shell-panel"
    // Fijo mientras exista la ventana: cambiar keyboardFocus recrea la superficie.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    visible: active || card.opacity > 0

    BackgroundEffect.blurRegion: Region {
        item: Config.glass.blur > 0 ? card : null
        radius: card.radius
    }

    // Clic en cualquier parte fuera de la tarjeta: cerrar.
    MouseArea {
        anchors.fill: parent
        onClicked: Panels.close()
    }

    // Esc cierra.
    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Panels.close()
    }

    Glass {
        id: card

        readonly property bool isPower: win.shownPanel === "power"
        radius: isPower ? 18 : 24
        // Mockup: right 16, top 68 = 8 px bajo la barra (la ventana ya empieza
        // donde termina la zona reservada de la barra).
        width: (isPower ? 250 : 340)
        height: content.implicitHeight + (isPower ? 12 : 28)
        x: win.width - width - Theme.size.margin
        y: 8 + offsetY

        // Animación de entrada del mockup (.in): opacidad, 4 px y 97 %.
        property real offsetY: win.active ? 0 : -4
        opacity: win.active ? 1 : 0
        scale: win.active ? 1 : 0.97
        transformOrigin: Item.TopRight
        Behavior on opacity {
            NumberAnimation {
                duration: win.active ? Theme.anim.enter : Theme.anim.fast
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
        // Al pasar de centro de control a apagado, el tamaño cambia suave.
        Behavior on width {
            enabled: card.opacity > 0.5
            NumberAnimation {
                duration: Theme.anim.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
        Behavior on height {
            enabled: card.opacity > 0.5
            NumberAnimation {
                duration: Theme.anim.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }

        // La tarjeta se traga los clics (si no, llegarían al MouseArea de fondo y cerrarían).
        MouseArea {
            anchors.fill: parent
        }

        Loader {
            id: content
            x: card.isPower ? 6 : 14
            y: card.isPower ? 6 : 14
            sourceComponent: win.shownPanel === "power" ? powerComp : (win.shownPanel === "control" ? controlComp : null)
        }
    }

    Component {
        id: controlComp
        ControlCenter {}
    }
    Component {
        id: powerComp
        PowerMenu {}
    }
}
