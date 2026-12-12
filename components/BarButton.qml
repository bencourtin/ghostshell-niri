import QtQuick
import qs.services

// BarButton: botón redondo de la barra.
//
// Lo visible mide 34 px (o lo que diga `visualSize`), pero la zona clicable
// ocupa todo el alto de la isla (44 px): el mínimo que pide el handoff.
//
// Si `available` es false, el botón se ve atenuado, no reacciona al clic y su
// tooltip explica en qué hito llega (regla del handoff: nada de controles
// falsos). El tooltip se muestra igual, para que se entienda por qué.
//
// El contenido (ícono, texto) se pone como hijo:
//   BarButton { tooltip: "Avisos"; Icon { name: "bell" } }

Item {
    id: root

    default property alias content: inner.data
    property real visualSize: Theme.size.button
    property real visualWidth: visualSize
    property color background: Theme.alpha(Theme.overlay, area.containsMouse && available ? 0.16 : 0.10)
    property bool available: true
    property string tooltip
    readonly property bool hovered: area.containsMouse

    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitWidth: Math.max(Theme.size.hit, visualWidth)
    implicitHeight: Theme.size.hit

    Rectangle {
        id: bg
        anchors.centerIn: parent
        width: root.visualWidth
        height: root.visualSize
        radius: height / 2
        color: root.background
        opacity: root.available ? 1 : 0.45
        // Al pulsar, un leve "hundimiento".
        scale: area.pressed && root.available ? 0.94 : 1
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: Theme.anim.fast
            }
        }

        Item {
            id: inner
            anchors.fill: parent
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (root.available)
                root.clicked(mouse);
        }
        onWheel: wheel => root.wheel(wheel)
    }

    // Tooltip con medio segundo de espera.
    Timer {
        id: hoverDelay
        interval: 500
        running: area.containsMouse && !area.pressed
    }
    Tooltip {
        target: root
        text: root.tooltip
        shown: area.containsMouse && !hoverDelay.running && !area.pressed
    }
}
