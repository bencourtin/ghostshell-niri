// Glass: el fondo de vidrio de islas y paneles (la clase ".g" del mockup).
//
// Dibuja la sombra, el color de vidrio (superficie con la opacidad de la
// config) y el borde fino. El desenfoque NO está aquí: lo hace niri detrás de
// la ventana, en la zona que la ventana pide con BackgroundEffect.blurRegion
// (ver bar/Bar.qml). Por eso este rectángulo es semitransparente.

import QtQuick
import QtQuick.Effects
import qs.services

Item {
    id: root

    property real radius: Theme.size.islandRadius
    property bool shadow: true

    RectangularShadow {
        visible: root.shadow
        anchors.fill: bg
        radius: bg.radius
        offset.y: Theme.shadowOffset
        blur: Theme.shadowBlur
        color: Theme.shadow
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: root.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder
        Behavior on color {
            ColorAnimation {
                duration: Theme.anim.normal
            }
        }
    }
}
