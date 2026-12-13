// PrivacyView: qué está usando micrófono, cámara o pantalla.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    id: root
    Binding { target: Privacy; property: "viewHeight"; value: body.implicitHeight + 28 }

    component UseRow: RowLayout {
        id: row
        property string name
        property string app
        property color tint
        property bool inUse: false
        property string action
        property bool available: true
        property string hint
        signal clicked
        Layout.fillWidth: true
        Layout.minimumHeight: Theme.size.hit
        spacing: 10
        Rectangle {
            implicitWidth: 10
            implicitHeight: 10
            radius: 5
            color: row.inUse ? row.tint : Theme.alpha(Theme.muted, 0.35)
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: row.name
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
            }
            Text {
                Layout.fillWidth: true
                text: row.app
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
        }
        Rectangle {
            id: button
            visible: row.inUse
            implicitWidth: label.implicitWidth + 32
            implicitHeight: Theme.size.hit
            radius: 14
            opacity: row.available ? 1 : 0.4
            color: Theme.alpha(Theme.overlay, area.containsMouse && row.available ? 0.08 : 0)
            border.width: 1
            border.color: Theme.alpha(Theme.overlay, 0.18)
            Text {
                id: label
                anchors.centerIn: parent
                text: row.action
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: row.available ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (row.available)
                    row.clicked()
            }
            Tooltip {
                target: button
                text: row.hint
                shown: area.containsMouse && row.hint !== ""
            }
        }
    }

    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                leftPadding: 4
                text: "En uso ahora"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 14
                font.bold: true
            }
            RoundIconButton { icon: "close"; onClicked: Panels.close() }
        }
        UseRow {
            name: "Micrófono"
            tint: "#e07b00"
            inUse: Privacy.mic
            app: Privacy.mic ? Privacy.unique(Privacy.micApps) + (Audio.micMuted ? " · silenciado" : "") : "sin uso"
            // Silencia la entrada predeterminada; el programa la sigue teniendo abierta.
            action: Audio.micMuted ? "Activar" : "Silenciar"
            available: Audio.micReady
            onClicked: Audio.toggleMicMute()
        }
        UseRow {
            name: "Cámara"
            tint: "#2e7d32"
            inUse: Privacy.camera
            app: Privacy.camera ? Privacy.unique(Privacy.cameraApps) : "sin uso"
            action: "Cortar"
            available: false
            hint: "Ciérrala desde el programa que la usa"
        }
        UseRow {
            name: "Pantalla compartida"
            tint: "#6a3fb5"
            inUse: Privacy.screen
            app: Privacy.screen ? Privacy.screenApps : "sin uso"
            action: "Cortar"
            available: Privacy.canStopScreen
            hint: Privacy.canStopScreen ? "" : "niri no puede detener este tipo de captura"
            onClicked: Privacy.stopScreen()
        }
    }
}
