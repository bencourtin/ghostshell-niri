// AppsIsland: isla 2 (avisos, apps, clima, chat IA).
//
// Cada botón abrirá el panel lateral en su pestaña (Avisos / Apps / Clima /
// Chat IA). Ese panel no existe todavía, así que en el hito 2 los botones
// están deshabilitados a la vista y su tooltip dice cuándo llegan.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Island {
    leftPadding: 5
    spacing: 4

    BarButton {
        available: false
        tooltip: "Avisos · llega con las notificaciones (hito 4)"
        Icon {
            anchors.centerIn: parent
            name: "bell"
        }
    }

    BarButton {
        available: false
        tooltip: "Apps · llega con el panel lateral (hito 4)"
        Icon {
            anchors.centerIn: parent
            name: "apps"
        }
    }

    // Chip del clima: ícono + temperatura. Sin datos hasta el hito 4.
    BarButton {
        available: false
        tooltip: "Clima · llega en el hito 4"
        visualWidth: chip.implicitWidth + 24
        background: Theme.alpha(Theme.accent, 0.18)
        RowLayout {
            id: chip
            anchors.centerIn: parent
            spacing: 7
            Icon {
                name: "cloudRain"
            }
            Text {
                text: "--°"
                color: Theme.text
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.body
                font.weight: Font.DemiBold
            }
        }
    }

    // Botón de IA: con el segundo acento ("warm"), como en el mockup.
    BarButton {
        available: false
        tooltip: "Chat IA · llega en el hito 6"
        background: Theme.alpha(Theme.warm, 0.2)
        Text {
            anchors.centerIn: parent
            text: "IA"
            color: Theme.warm
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.small + 1
            font.weight: Font.DemiBold
        }
    }
}
