import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.components

Item {
    id: root
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // GNU date consulta tzdata para el mismo instante en ambas ciudades.
    component CityClock: Process {
        id: city
        required property string zone
        property date civil: new Date(NaN)
        readonly property string instant: "@" + Math.floor(clock.date.getTime() / 60000) * 60
        environment: ({TZ: zone})
        function update() {
            if (!running) {
                command = ["date", "--date", instant, "+%Y %m %d %H %M"];
                running = true;
            }
        }
        Component.onCompleted: update()
        onInstantChanged: if (zone) update()
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(" ").map(Number);
                if (parts.length === 5)
                    city.civil = new Date(Date.UTC(parts[0], parts[1] - 1, parts[2], parts[3], parts[4]));
            }
        }
        readonly property string time: {
            if (isNaN(civil.getTime())) return "…";
            const hours = civil.getUTCHours();
            const minutes = String(civil.getUTCMinutes()).padStart(2, "0");
            return Config.general.clock24 ? String(hours).padStart(2, "0") + ":" + minutes
                : (hours % 12 || 12) + ":" + minutes + (hours < 12 ? "a" : "p");
        }
    }
    CityClock { id: scl; zone: "America/Santiago" }
    CityClock { id: sha; zone: "Asia/Shanghai" }

    component City: Column {
        required property string label
        required property string value
        spacing: 0
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.label; color: Theme.muted; font.family: Theme.font.cjk; font.pixelSize: 10 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.value; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: Config.verticalBar ? 11 : 14; font.bold: true }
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
