// VolumeView: la isla muestra el volumen al cambiarlo (300×44).

import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 12

        Text {
            text: Audio.muted ? "MUDO" : "VOL"
            color: Audio.muted ? Theme.muted : Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 12
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: Theme.alpha(Theme.overlay, 0.14)
            Rectangle {
                width: parent.width * Math.min(1, Audio.volume)
                height: parent.height
                radius: 4
                color: Audio.muted ? Theme.muted : Theme.accent
                Behavior on width {
                    NumberAnimation {
                        duration: Theme.anim.fast
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
        Text {
            text: Audio.percent + "%"
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 12
            font.weight: Font.Bold
        }
    }
}
