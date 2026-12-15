import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

Item {
    id: root
    SystemClock { id: clock; precision: SystemClock.Minutes }

    CityClock { id: scl; zone: "America/Santiago"; now: clock.date }
    CityClock { id: sha; zone: "Asia/Shanghai"; now: clock.date }

    component City: Column {
        required property string label
        required property string value
        spacing: 0
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.label; color: Theme.muted; font.family: Theme.font.cjk; font.pixelSize: 10 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.value; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: Config.verticalBar ? 11 : 14; font.bold: true }
    }
    // Círculo con el clima de casa, a la izquierda.
    WeatherScene {
        visible: !Config.verticalBar && available
        width: 36
        height: 36
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
    }

    GridLayout {
        anchors.centerIn: parent
        columns: Config.verticalBar ? 1 : 3
        rowSpacing: 5
        columnSpacing: 14
        City { Layout.alignment: Qt.AlignCenter; label: Config.verticalBar ? "SCL" : "Santiago"; value: scl.time }
        Text {
            visible: !Config.verticalBar
            readonly property bool zh: Config.bar.dateLang === "zh"
            readonly property date day: new Date(scl.civil.getUTCFullYear(), scl.civil.getUTCMonth(), scl.civil.getUTCDate(), 12)
            text: isNaN(day.getTime()) ? "" : Qt.locale(zh ? "zh_CN" : "es_ES").toString(day, zh ? "M月d日 dddd" : "ddd d MMM")
            color: Theme.muted
            font.family: zh ? Theme.font.cjk : Theme.font.sans
            font.pixelSize: Theme.font.body
        }
        City { Layout.alignment: Qt.AlignCenter; label: "上海"; value: sha.time }
        AlbumArt {
            visible: Config.verticalBar && IslandState.showsMedia
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            player: Media.active
        }
    }
}
