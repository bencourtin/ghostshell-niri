// AppsIsland: isla 2 (avisos, apps, clima, chat IA).
//
// Cada botón abre el panel lateral en su pestaña (Avisos / Apps / Clima).
// El botón de avisos lleva un punto si hay avisos sin ver; el chip del clima
// muestra el estado y la temperatura de casa. IA abre el chat.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Island {
    id: root

    // Monitor de esta barra: el panel se abre en el mismo.
    required property string output

    leftPadding: 5
    spacing: 4

    function bg(tab: string, hovered: bool): color {
        return Panels.current === "side:" + tab ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.overlay, hovered ? 0.16 : 0.10);
    }

    BarButton {
        id: bell
        tooltip: Notifs.list.length > 0 ? "Avisos · " + Notifs.list.length + (Notifs.dnd ? " · no molestar" : "") : "Avisos" + (Notifs.dnd ? " · no molestar" : "")
        background: root.bg("info", hovered)
        onClicked: Panels.toggle("side:info", root.output)
        Icon {
            anchors.centerIn: parent
            name: Notifs.dnd ? "bell-off" : "bell"
        }
        // Tarjetas en pantalla.
        Rectangle {
            visible: Toasts.count > 0
            x: parent.width - 15
            y: 1
            width: 16
            height: 16
            radius: 8
            color: Toasts.colorOf(Toasts.worst)
            Text {
                anchors.centerIn: parent
                text: Toasts.count
                color: "#0b1117"
                font.family: Theme.font.sans
                font.pixelSize: 10
                font.weight: Font.Bold
            }
        }
        // Avisos sin ver.
        Rectangle {
            visible: Notifs.unread > 0 && Toasts.count === 0
            x: parent.width - 11
            y: 3
            width: 9
            height: 9
            radius: 4.5
            color: Theme.warm
            border.width: 1
            border.color: Theme.surface
        }
    }

    BarButton {
        tooltip: "Apps · clic derecho para abrir el lanzador"
        background: root.bg("apps", hovered)
        onClicked: mouse => Panels.toggle(mouse.button === Qt.RightButton ? "launcher" : "side:apps", root.output)
        Icon {
            anchors.centerIn: parent
            name: "apps"
        }
    }

    // Chip del clima: ícono + temperatura de casa.
    BarButton {
        id: wchip
        readonly property var w: Weather.home
        tooltip: w.ok ? w.name + " · " + Weather.describe(w.current.code) + ", " + w.current.temp + "°" : "Clima · cargando"
        visualWidth: Config.verticalBar ? visualSize : chip.implicitWidth + 24
        background: Panels.current === "side:clima" ? Theme.alpha(Theme.accent, 0.3) : Theme.alpha(Theme.accent, hovered ? 0.24 : 0.18)
        onClicked: Panels.toggle("side:clima", root.output)
        RowLayout {
            id: chip
            anchors.centerIn: parent
            spacing: 7
            WeatherScene {
                id: mini
                visible: available
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                density: 0.25
                fps: 15
            }
            Icon {
                visible: !mini.available
                name: wchip.w.ok ? Weather.icon(wchip.w.current.code, wchip.w.current.isDay) : "cloud"
                size: 18
            }
            Text {
                visible: !Config.verticalBar
                text: wchip.w.ok ? wchip.w.current.temp + "°" : "--°"
                color: Theme.text
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.body
                font.weight: Font.DemiBold
            }
        }
    }

    // Botón de IA: con el segundo acento ("warm"); con el chat abierto, relleno
    // con el acento (y la órbita gira un cuarto de vuelta).
    BarButton {
        id: ai
        readonly property bool open: Panels.current === "side:chat"
        tooltip: "Chat IA · " + Chat.current.name + (Chat.busy ? " · respondiendo…" : "")
        background: open ? Theme.accent : Theme.alpha(Theme.warm, hovered ? 0.28 : 0.18)
        onClicked: Panels.toggle("side:chat", root.output)
        AiIcon {
            anchors.centerIn: parent
            variant: Config.ai.icon
            color: ai.open ? Theme.accentFg : Theme.warm
            rotation: ai.open && variant === "orbit" ? 90 : 0
            Behavior on rotation {
                NumberAnimation {
                    duration: Theme.anim.spring
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.6
                }
            }
        }
    }
}
