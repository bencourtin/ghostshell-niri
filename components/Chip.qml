// Chip: botón en píldora de 44 px con texto e ícono opcional. `on` lo rellena.

import QtQuick
import qs.services

Rectangle {
    id: root
    property string text
    property string icon
    property bool on: false
    signal clicked

    implicitWidth: row.implicitWidth + 28
    implicitHeight: Theme.size.hit
    radius: height / 2
    color: on ? Theme.accent : Theme.alpha(Theme.overlay, area.containsMouse ? 0.16 : 0.09)
    scale: area.pressed ? 0.95 : 1

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            name: root.icon
            size: 16
            color: root.on ? Theme.accentFg : Theme.text
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            textFormat: Text.PlainText
            color: root.on ? Theme.accentFg : Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
