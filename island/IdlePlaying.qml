// IdlePlaying: reposo con música. Carátula, título y ecualizador decorativo.

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

Item {
    SystemClock { id: clock; precision: SystemClock.Minutes }
    CityClock { id: scl; zone: "America/Santiago"; now: clock.date }
    CityClock { id: sha; zone: "Asia/Shanghai"; now: clock.date }

    component CityLine: Text {
        Layout.alignment: Qt.AlignRight
        font.family: Theme.font.mono
        font.pixelSize: 10
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 16
        spacing: 12

        AlbumArt {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 8
            player: Media.active
        }

        Text {
            Layout.fillWidth: true
            text: Media.active ? (Media.active.trackTitle || Media.active.identity) : ""
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.body
            font.weight: Font.Bold
        }

        ColumnLayout {
            spacing: 0
            CityLine { text: scl.time + " SCL"; color: Theme.text }
            CityLine { text: sha.time + " 上海"; color: Theme.muted }
        }

        // 5 barras que suben y bajan (no es audio real: eso es la pestaña Media).
        Row {
            Layout.preferredHeight: 18
            height: 18
            spacing: 2
            Repeater {
                model: [10, 16, 12, 18, 9]
                delegate: Rectangle {
                    required property int modelData
                    required property int index
                    // Row solo coloca en x; la y la fijamos para alinear abajo.
                    y: 18 - modelData
                    width: 3
                    height: modelData
                    radius: 1.5
                    color: Theme.warm
                    transformOrigin: Item.Bottom
                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        running: Theme.anim.scale > 0
                        NumberAnimation { from: 0.3; to: 1; duration: 450 + index * 90; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1; to: 0.3; duration: 450 + index * 90; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }
}
