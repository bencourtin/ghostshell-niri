// Tile: acceso rápido del centro de control (48 px de alto).
//
//   on         encendido: fondo del acento y texto "accentFg"
//   wide       muestra nombre y estado junto al ícono; si no, solo el ícono
//              (el nombre va en el tooltip)
//   available  false = atenuado y sin clic; el tooltip explica por qué
//
// El ancho lo pone el contenedor (la grilla de 6 columnas del panel).

import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root

    property string icon           // nombre en icons/
    property string name
    property string sub
    property bool on: false
    property bool wide: true
    property bool available: true
    property bool clickable: true  // false = solo muestra estado (sin hover)
    property string tooltip: name + ": " + sub

    signal clicked

    implicitHeight: 48

    Rectangle {
        anchors.fill: parent
        radius: 16
        opacity: root.available ? 1 : 0.45
        color: root.on ? Theme.accent : Theme.alpha(Theme.overlay, area.containsMouse && root.available && root.clickable ? 0.15 : 0.09)
        scale: area.pressed && root.available && root.clickable ? 0.96 : 1
        Behavior on color {
            ColorAnimation {
                duration: Theme.anim.normal
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.wide ? 12 : 0
            anchors.rightMargin: root.wide ? 8 : 0
            spacing: 10

            Item {
                Layout.alignment: root.wide ? Qt.AlignVCenter : Qt.AlignCenter
                Layout.fillWidth: !root.wide
                implicitWidth: 20
                implicitHeight: 20
                Icon {
                    anchors.centerIn: parent
                    name: root.icon
                    size: 20
                    color: root.on ? Theme.accentFg : Theme.text
                }
            }
            ColumnLayout {
                visible: root.wide
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: root.name
                    elide: Text.ElideRight
                    color: root.on ? Theme.accentFg : Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
                Text {
                    Layout.fillWidth: true
                    text: root.sub
                    elide: Text.ElideRight
                    color: root.on ? Theme.accentFg : Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 11
                }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.available && root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.available && root.clickable)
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
