// GameView: qué cambia el modo juego (se abre desde el menú o "> modo juego").

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 10
        anchors.bottomMargin: 14
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "Modo juego"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 15
                font.weight: Font.Bold
            }
            Rectangle {
                implicitHeight: Theme.size.hit
                implicitWidth: label.implicitWidth + 32
                radius: 14
                color: Theme.accent
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: GameMode.active ? "Desactivar" : "Activar"
                    color: Theme.accentFg
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: GameMode.toggle()
                }
            }
            RoundIconButton { icon: "close"; tooltip: "Cerrar"; onClicked: Panels.close() }
        }
        Repeater {
            model: [["Desenfoque", "apagado", "encendido"], ["Animaciones", "apagadas", "encendidas"], ["Avisos", "silenciados", "visibles"], ["Modelos de IA", "descargados", "sin cambios"]]
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: modelData[0]
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                }
                Text {
                    text: GameMode.active ? modelData[1] : modelData[2]
                    color: GameMode.active ? Theme.accent : Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
            }
        }
    }
}
