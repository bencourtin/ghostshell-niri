// MenuButton: fila clicable de un menú (44 px de alto, el mínimo del handoff).
// `available: false` la atenúa y la desactiva.

import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: btn
    property string text
    property bool filled: false
    property bool available: true
    property color textColor: Theme.text
    signal clicked
    Layout.fillWidth: true
    implicitHeight: Theme.size.hit
    radius: 12
    opacity: available ? 1 : 0.45
    color: Theme.alpha(Theme.overlay, (filled ? 0.08 : 0) + (ma.containsMouse && available ? 0.08 : 0))
    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.fast
        }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        text: btn.text
        color: btn.textColor
        font.family: Theme.font.sans
        font.pixelSize: Theme.font.body
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: btn.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (btn.available)
            btn.clicked()
    }
}
