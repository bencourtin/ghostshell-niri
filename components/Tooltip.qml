import QtQuick
import Quickshell
import qs.services

// Tooltip: etiqueta pequeña que aparece debajo de un elemento de la barra.
//
// Es un PopupWindow (xdg_popup): una superficie aparte anclada al elemento,
// así puede salir de los límites de la ventana de la barra.
//
//   Tooltip { target: miBoton; text: "Volumen 40 %"; shown: hover }

PopupWindow {
    id: root

    required property Item target
    property string text
    property bool shown: false

    // Anclado al borde inferior del elemento, centrado, 6 px más abajo.
    anchor.item: target
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6

    visible: shown && text !== ""
    color: "transparent"
    implicitWidth: label.implicitWidth + 24
    implicitHeight: 30

    Rectangle {
        anchors.fill: parent
        radius: 10
        // Casi opaco: el tooltip no pide desenfoque.
        color: Theme.alpha(Theme.surface2, 0.96)
        border.width: 1
        border.color: Theme.alpha(Theme.outlineVariant, 0.6)

        Text {
            id: label
            anchors.centerIn: parent
            text: root.text
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.small + 1
        }
    }
}
