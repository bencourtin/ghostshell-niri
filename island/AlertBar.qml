// AlertBar: la isla en reposo mientras hay avisos en pantalla (o retenidos por
// No molestar). Punto y brillo del color del nivel más grave.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

RowLayout {
    id: root
    anchors.fill: parent
    anchors.leftMargin: 22
    anchors.rightMargin: 22
    spacing: 12

    readonly property bool quiet: Notifs.dnd && Toasts.count === 0
    readonly property color tint: quiet ? Theme.accent : Toasts.colorOf(Toasts.worst)

    Rectangle {
        id: dot
        Layout.preferredWidth: 9
        Layout.preferredHeight: 9
        radius: 5
        color: root.tint
        SequentialAnimation on opacity {
            running: !root.quiet && Toasts.worst === "crit" && Theme.anim.scale >= 1
            loops: Animation.Infinite
            alwaysRunToEnd: true
            NumberAnimation { to: 0.3; duration: 500 }
            NumberAnimation { to: 1; duration: 500 }
        }
    }
    Icon {
        name: root.quiet ? "moon" : "bell"
        color: root.tint
    }
    Text {
        text: root.quiet ? "No molestar" : Toasts.count + (Toasts.count === 1 ? " aviso" : " avisos")
        color: Theme.text
        font.family: Theme.font.sans
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }
    Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.quiet ? Toasts.held + (Toasts.held === 1 ? " retenido" : " retenidos") : Toasts.latest
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Theme.font.sans
        font.pixelSize: 12
    }
}
