// HeaderButton: botón de ícono de 44 px, sin fondo, para cabeceras de panel.
// `available: false` lo atenúa y desactiva; el tooltip explica por qué.

import QtQuick
import qs.services

Item {
    id: root

    property string icon
    property string tooltip
    property bool available: true
    signal clicked

    implicitWidth: Theme.size.hit
    implicitHeight: Theme.size.hit

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.alpha(Theme.overlay, area.containsMouse && root.available ? 0.12 : 0)
        Behavior on color {
            ColorAnimation {
                duration: Theme.anim.fast
            }
        }
    }
    Icon {
        anchors.centerIn: parent
        name: root.icon
        opacity: root.available ? 1 : 0.4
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
