// MediaView: la isla anuncia una canción nueva (420×110).
// Carátula, título, artista · reproductor, progreso y pausa.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    readonly property var p: Media.active

    // La posición de MPRIS no se actualiza sola: hay que pedirla.
    Timer {
        running: p !== null && p.isPlaying
        interval: 1000
        repeat: true
        onTriggered: p.positionChanged()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 14

        AlbumArt {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 64
            radius: 14
            player: p
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: p?.trackTitle || p?.identity || ""
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 15
                font.weight: Font.Bold
            }
            Text {
                Layout.fillWidth: true
                text: [p?.trackArtist, p?.identity].filter(Boolean).join(" · ")
                elide: Text.ElideRight
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 12
            }
            // Solo si el reproductor informa la duración (Firefox no lo hace).
            Rectangle {
                visible: (p?.lengthSupported ?? false) && p.length > 0
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Theme.alpha(Theme.overlay, 0.14)
                Rectangle {
                    width: (p && p.length > 0) ? parent.width * Math.min(1, p.position / p.length) : 0
                    height: 4
                    radius: 2
                    color: Theme.warm
                }
            }
        }

        RoundIconButton {
            icon: p?.isPlaying ? "pause" : "play"
            filledBg: Theme.text
            iconColor: Theme.surface
            available: p?.canTogglePlaying ?? false
            onClicked: p.togglePlaying()
        }
    }
}
