// TrayIsland: isla 4 (apps en segundo plano, temperatura, red, volumen).
//
// Bandeja: Quickshell.Services.SystemTray hace de "host" StatusNotifierItem,
// así que Steam, Discord, Spotify... aparecen solos.
//   clic izquierdo -> menú propio (Mostrar ventana / Salir), como el mockup
//   clic derecho   -> menú completo de la app
//   clic medio     -> acción secundaria de la app
// Un punto "warm" marca las apps que piden atención.
//
// Temperatura: CPU (Sensors). Red: ícono según Network. Volumen: clic =
// silenciar, rueda = ±5 %. El resto (centro de control) llega en el hito 3.

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.services
import qs.components

Island {
    id: root

    // La ventana de la barra: el menú nativo de las apps se ubica relativo a ella.
    required property var barWindow

    leftPadding: 6
    rightPadding: 16
    spacing: 9

    // ---------- apps en segundo plano ----------
    RowLayout {
        spacing: 2
        visible: trayRepeater.count > 0 && Config.bar.showTray

        Repeater {
            id: trayRepeater
            model: SystemTray.items

            delegate: Item {
                id: slot
                required property SystemTrayItem modelData
                visible: modelData.status !== Status.Passive
                Layout.preferredWidth: visible ? 34 : 0
                Layout.preferredHeight: 42

                Rectangle {
                    anchors.centerIn: parent
                    width: 30
                    height: 30
                    radius: 9
                    color: Theme.alpha(Theme.overlay, area.containsMouse || (menu.open && menu.item === slot.modelData) ? 0.12 : 0)
                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.anim.fast
                        }
                    }
                }

                // Algunas apps (Steam: "steam_tray_mono") mandan un ícono
                // monocromo blanco pensado para paneles oscuros: en modo claro
                // desaparece. A esos los teñimos con el color del texto; los
                // íconos a color se dejan tal cual.
                readonly property bool mono: /mono|symbolic|panel/i.test(String(modelData.icon))

                IconImage {
                    id: icon
                    anchors.centerIn: parent
                    implicitSize: 20
                    source: slot.modelData.icon
                    asynchronous: true
                    layer.enabled: slot.mono
                    layer.effect: MultiEffect {
                        // brightness -1 lo lleva a negro y colorization lo tiñe:
                        // así queda del color pedido sin importar el original.
                        brightness: -1
                        colorization: 1
                        colorizationColor: Theme.text
                    }
                }

                // Pide atención: punto en la esquina.
                Rectangle {
                    visible: slot.modelData.status === Status.NeedsAttention
                    x: parent.width - 12
                    y: 5
                    width: 9
                    height: 9
                    radius: 4.5
                    color: Theme.warm
                    border.width: 1
                    border.color: Theme.surface
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        const it = slot.modelData;
                        if (mouse.button === Qt.MiddleButton) {
                            it.secondaryActivate();
                        } else if (mouse.button === Qt.RightButton) {
                            menu.open = false;
                            if (it.hasMenu) {
                                const p = slot.mapToItem(null, 0, slot.height + 10);
                                it.display(root.barWindow, p.x, p.y);
                            }
                        } else {
                            const same = menu.open && menu.item === it;
                            menu.open = false;
                            if (!same) {
                                menu.item = it;
                                menu.anchorItem = slot;
                                menu.open = true;
                            }
                        }
                    }
                    onWheel: wheel => slot.modelData.scroll(wheel.angleDelta.y, false)
                }

                Timer {
                    id: delay
                    interval: 500
                    running: area.containsMouse
                }
                Tooltip {
                    target: slot
                    text: slot.modelData.tooltipTitle || slot.modelData.title || slot.modelData.id
                    shown: area.containsMouse && !delay.running && !menu.open
                }
            }
        }
    }

    Separator {
        visible: trayRepeater.count > 0 && Config.bar.showTray
    }

    // ---------- temperatura de la CPU ----------
    Text {
        visible: Sensors.cpuTemp >= 0 && Config.bar.showTemp
        text: Sensors.cpuTemp + "°C"
        color: Theme.warm
        font.family: Theme.font.mono
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    Separator {
        visible: Sensors.cpuTemp >= 0 && Config.bar.showTemp
    }

    // ---------- red ----------
    BarButton {
        visualSize: 30
        background: Theme.alpha(Theme.overlay, hovered ? 0.12 : 0)
        tooltip: Network.kind === "none" ? "Sin conexión" : (Network.name + (Network.online ? "" : " · sin internet"))
        Icon {
            anchors.centerIn: parent
            name: Network.kind === "wired" ? "wired" : (Network.kind === "wifi" ? "wifi" : "wifiOff")
            color: Network.online ? Theme.text : Theme.danger
        }
    }

    // ---------- volumen ----------
    BarButton {
        visualSize: 30
        visualWidth: volRow.implicitWidth + 14
        background: Theme.alpha(Theme.overlay, hovered ? 0.12 : 0)
        tooltip: Audio.muted ? "Silenciado · clic para activar" : "Volumen · clic para silenciar, rueda para ajustar"
        onClicked: Audio.toggleMute()
        onWheel: wheel => Audio.step(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
        RowLayout {
            id: volRow
            anchors.centerIn: parent
            spacing: 5
            Icon {
                name: Audio.muted ? "volumeMute" : (Audio.volume < 0.4 ? "volumeLow" : "volume")
                color: Audio.muted ? Theme.muted : Theme.text
            }
            Text {
                text: Audio.percent + "%"
                color: Audio.muted ? Theme.muted : Theme.text
                font.family: Theme.font.mono
                font.pixelSize: 12
            }
        }
    }

    TrayMenu {
        id: menu
    }
}
