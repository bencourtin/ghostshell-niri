// Isla compacta durante el enfoque: anillo, tiempo, ronda, retenidas y pausa.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

GridLayout {
    anchors.fill: parent
    anchors.leftMargin: Config.verticalBar ? 0 : 14
    anchors.rightMargin: Config.verticalBar ? 0 : 0
    columns: Config.verticalBar ? 1 : 6
    columnSpacing: 12
    rowSpacing: 4

    Ring { Layout.alignment: Qt.AlignCenter; value: Focus.fraction }
    Text {
        Layout.alignment: Qt.AlignCenter
        text: Focus.clockText
        color: Theme.text
        font.family: Theme.font.mono
        font.pixelSize: Config.verticalBar ? 11 : 16
    }
    Text {
        visible: !Config.verticalBar
        text: (Focus.paused ? "En pausa · " : Focus.phase === "break" ? "Descanso " : "Enfoque ") + Focus.round + "/4"
        color: Theme.muted
        font.family: Theme.font.sans
        font.pixelSize: 12
    }
    Item { Layout.fillWidth: true; visible: !Config.verticalBar }
    Text {
        visible: !Config.verticalBar && Focus.held > 0
        text: Focus.held + (Focus.held === 1 ? " retenida" : " retenidas")
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 10
    }
    RoundIconButton {
        Layout.alignment: Qt.AlignCenter
        icon: Focus.paused ? "play" : "pause"
        iconColor: Theme.accent
        tooltip: Focus.paused ? "Reanudar" : "Pausar"
        onClicked: Focus.toggle()
    }
}
