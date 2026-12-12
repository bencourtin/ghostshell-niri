// NotifView: la isla anuncia una notificación (380×110).
// "APP · ahora" en mono con el color warm, título y una o dos líneas del cuerpo.
// El clic lo maneja CenterIsland (acción por defecto y descartar).

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.components
import Quickshell.Services.Notifications
import qs.services

Item {
    readonly property var n: IslandState.payload

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 14

        // Imagen de la notificación (p. ej. foto de contacto) si la trae.
        ClippingRectangle {
            visible: (n?.image ?? "") !== ""
            Layout.preferredWidth: 52
            Layout.preferredHeight: 52
            radius: 14
            color: "transparent"
            Image {
                anchors.fill: parent
                source: n?.image ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(104, 104)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: (n?.appName || "Aviso").toUpperCase() + " · ahora"
                elide: Text.ElideRight
                color: Theme.warm
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: n?.summary ?? ""
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 15
                font.weight: Font.Bold
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: n?.body ?? ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 13
            }
        }
        RoundIconButton {
            visible: n?.urgency === NotificationUrgency.Critical || Config.general.notifSeconds === 0
            icon: "close"
            tooltip: "Ocultar y conservar en Avisos"
            onClicked: IslandState.dismiss()
        }
    }
}
