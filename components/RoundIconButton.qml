// RoundIconButton: botón redondo de 44 px con un ícono (controles de música,
// acciones de paneles). Fondo transparente salvo que se pase `filledBg`.

import QtQuick
import qs.services

Item {
    id: root

    property string icon
    property color iconColor: Theme.text
    property color filledBg: "transparent"
    property bool available: true
    property string tooltip
    property real iconSize: 16
    signal clicked

    implicitWidth: Theme.size.hit
    implicitHeight: Theme.size.hit
    opacity: available ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.filledBg.a > 0 ? root.filledBg : Theme.alpha(Theme.overlay, area.containsMouse && root.available ? 0.12 : 0)
        scale: area.pressed && root.available ? 0.92 : 1
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
    }
    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.iconSize
        color: root.iconColor
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.available)
            root.clicked()
    }
    Timer {
        id: delay
        interval: 500
        running: area.containsMouse
    }
    Tooltip {
        target: root
        text: root.tooltip
        shown: area.containsMouse && !delay.running
    }
}
