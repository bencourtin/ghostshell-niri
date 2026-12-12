// IdleClock: reposo sin música. Hora + fecha en mandarín ("M月d日 dddd") o en
// español, según Ajustes > Barra e islas > Fecha. Hora en 24 h o 12 h (General).

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

Item {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: 14
        Text {
            text: Qt.formatTime(clock.date, Config.general.clock24 ? "HH:mm" : "h:mm AP")
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.body
            font.weight: Font.Bold
        }
        Text {
            readonly property bool zh: Config.bar.dateLang === "zh"
            text: zh ? Qt.locale("zh_CN").toString(clock.date, "M月d日 dddd") : Qt.locale("es_ES").toString(clock.date, "dddd d 'de' MMMM")
            color: Theme.muted
            font.family: zh ? Theme.font.cjk : Theme.font.sans
            font.pixelSize: Theme.font.body
        }
    }
}
