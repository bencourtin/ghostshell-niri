// IdleClock: reposo sin música. Hora + fecha en mandarín ("M月d日 dddd").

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
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.body
            font.weight: Font.Bold
        }
        Text {
            text: Qt.locale("zh_CN").toString(clock.date, "M月d日 dddd")
            color: Theme.muted
            font.family: Theme.font.cjk
            font.pixelSize: Theme.font.body
        }
    }
}
