// Isla en reposo con la tarjeta pendiente (400×44).

import QtQuick
import QtQuick.Layouts
import qs.services

RowLayout {
    anchors.fill: parent
    anchors.leftMargin: 24
    anchors.rightMargin: 14
    spacing: 16
    Text {
        text: Hsk.card?.h ?? ""
        color: Theme.text
        font.family: Theme.font.cjk
        font.pixelSize: 22
    }
    Text {
        Layout.fillWidth: true
        text: Hsk.card?.p ?? ""
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 13
    }
    Text {
        text: Hsk.card?.lv ? "HSK " + Hsk.card.lv : "mía"
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 10
    }
}
