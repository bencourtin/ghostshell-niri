// RecView: la isla mientras se graba la pantalla.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    id: root
    readonly property string time: String(Math.floor(Capture.seconds / 60)).padStart(2, "0") + ":" + String(Capture.seconds % 60).padStart(2, "0")

    GridLayout {
        anchors.fill: parent
        anchors.leftMargin: Config.verticalBar ? 4 : 18
        anchors.rightMargin: Config.verticalBar ? 4 : 2
        columns: Config.verticalBar ? 1 : 3
        columnSpacing: 12
        rowSpacing: 6

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 10
            implicitHeight: 10
            radius: 5
            color: "#c62828"
            SequentialAnimation on opacity {
                running: Theme.anim.scale > 0
                loops: Animation.Infinite
                NumberAnimation { from: 1; to: 0.35; duration: 800 }
                NumberAnimation { from: 0.35; to: 1; duration: 800 }
            }
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Config.verticalBar ? Text.AlignHCenter : Text.AlignLeft
            text: Config.verticalBar ? root.time : "REC " + root.time + " · " + Capture.recordKind
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: Config.verticalBar ? 10 : 12
        }
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Config.verticalBar ? 32 : stopText.implicitWidth + 32
            implicitHeight: Config.verticalBar ? 32 : 40
            radius: height / 2
            color: "#c62828"
            Icon {
                anchors.centerIn: parent
                visible: Config.verticalBar
                name: "stop"
                size: 16
                color: "white"
            }
            Text {
                id: stopText
                anchors.centerIn: parent
                text: "Detener"
                visible: !Config.verticalBar
                color: "white"
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.bold: true
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Capture.stop()
            }
        }
    }
}
