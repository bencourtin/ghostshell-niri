// SerialView: la isla anuncia un puerto serie recién conectado (360×120).
// Clic (en CenterIsland) abre el dashboard en la pestaña Dev.

import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    readonly property string dev: IslandState.payload ?? ""

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: dev
                color: Theme.text
                font.family: Theme.font.mono
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Text {
                text: DevInfo.serialInfo[dev] || "serie"
                elide: Text.ElideRight
                Layout.maximumWidth: 160
                color: Theme.accent
                font.family: Theme.font.mono
                font.pixelSize: 12
            }
        }
        // Pulso decorativo: indica "dispositivo nuevo".
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 4
            radius: 2
            color: Theme.alpha(Theme.accent, 0.25)
            Rectangle {
                id: pulse
                height: 4
                radius: 2
                width: parent.width * 0.3
                color: Theme.accent
                SequentialAnimation on x {
                    loops: Animation.Infinite
                    NumberAnimation { from: 0; to: pulse.parent.width * 0.7; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { from: pulse.parent.width * 0.7; to: 0; duration: 900; easing.type: Easing.InOutSine }
                }
            }
        }
        Text {
            text: "dispositivo conectado · ver en Dev"
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 12
        }
    }
}
