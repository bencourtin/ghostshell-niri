// Resumen al terminar un bloque: cuántas notificaciones se retuvieron.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

RowLayout {
    anchors.fill: parent
    anchors.leftMargin: 22
    anchors.rightMargin: 10
    spacing: 12
    Icon { name: "bell"; color: Theme.accent }
    Text {
        Layout.fillWidth: true
        text: Focus.summary + (Focus.summary === 1 ? " retenida" : " retenidas")
        color: Theme.text
        font.family: Theme.font.sans
        font.pixelSize: 15
        font.weight: Font.Bold
    }
    Chip {
        text: "Ver"
        on: true
        onClicked: {
            IslandState.dismiss();
            if (History.enabled) {
                History.filter = "held";
                Panels.open("history", "");
            } else {
                Panels.open("side:info", "");
            }
        }
    }
    RoundIconButton {
        icon: "close"
        onClicked: IslandState.dismiss()
    }
}
