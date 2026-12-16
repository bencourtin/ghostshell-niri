// Isla en reposo con el repo de la ventana enfocada.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

RowLayout {
    anchors.fill: parent
    anchors.leftMargin: 20
    anchors.rightMargin: 20
    spacing: 12
    Icon { name: "folder"; color: Theme.accent }
    Text {
        text: Project.info?.name ?? ""
        Layout.maximumWidth: 150
        elide: Text.ElideRight
        color: Theme.text
        font.family: Theme.font.sans
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }
    Icon { name: "git-branch"; size: 13; color: Theme.muted }
    Text {
        Layout.fillWidth: true
        text: Project.info?.branch ?? ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 11
    }
    Text {
        text: !Project.info ? "" : Project.info.changes === 0 ? "limpio" : Project.info.changes + (Project.info.changes === 1 ? " cambio" : " cambios")
        color: Theme.accent
        font.family: Theme.font.mono
        font.pixelSize: 11
    }
}
