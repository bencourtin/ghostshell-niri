import QtQuick
import qs.services
import qs.components

// Botón de las filas de Ajustes (44 px de zona de clic).

Rectangle {
    id: root
    property string label
    property string icon
    property bool on: false
    property bool available: true
    property bool mono: false
    signal clicked

    implicitWidth: Math.max(44, caption.implicitWidth + 26)
    implicitHeight: Theme.size.hit
    radius: 14
    opacity: available ? 1 : 0.45
    color: on ? Theme.accent : Theme.alpha(Theme.overlay, area.containsMouse && available ? 0.08 : 0)
    border.width: 1
    border.color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)

    Icon {
        anchors.centerIn: parent
        visible: root.icon !== ""
        name: root.icon
        size: 16
        color: root.on ? Theme.accentFg : Theme.text
    }
    Text {
        id: caption
        anchors.centerIn: parent
        text: root.label
        textFormat: Text.PlainText
        color: root.on ? Theme.accentFg : Theme.text
        font.family: root.mono ? Theme.font.mono : Theme.font.sans
        font.pixelSize: 12
        font.weight: Font.Medium
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.available)
            root.clicked()
    }
}
