// TrayIsland: isla 4 (apps en segundo plano, juegos, teclado y volumen).
//
// Bandeja: Quickshell.Services.SystemTray hace de "host" StatusNotifierItem,
// así que Steam, Discord, Spotify... aparecen solos.
//   clic izquierdo -> menú propio (Mostrar ventana / Salir), como el mockup
//   clic derecho   -> menú completo de la app
//   clic medio     -> acción secundaria de la app
// Un punto "warm" marca las apps que piden atención.
//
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
    GridLayout {
        columns: Config.verticalBar ? 1 : -1
        rows: Config.verticalBar ? -1 : 1
        rowSpacing: 2
        columnSpacing: 2
        visible: trayRepeater.count > 0 && Config.bar.showTray

        Repeater {
            id: trayRepeater
            model: SystemTray.items

            delegate: Item {
                id: slot
                required property SystemTrayItem modelData
                visible: modelData.status !== Status.Passive
                Layout.preferredWidth: Theme.size.hit
                Layout.preferredHeight: Theme.size.hit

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
                        // Primero se aplana a negro (tema claro) o a blanco (oscuro)
                        // y luego se tiñe. Teñir el negro en tema oscuro dejaba
                        // el ícono negro sobre negro.
                        brightness: Theme.light ? -1 : 1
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
                                const p = slot.mapToItem(null, Config.barEdge === "left" ? slot.width : 0, Config.barEdge === "top" ? slot.height : 0);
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
        Layout.preferredWidth: Config.verticalBar ? 20 : 1
        Layout.preferredHeight: Config.verticalBar ? 1 : 20
        visible: trayRepeater.count > 0 && Config.bar.showTray
    }

    BarButton {
        visualSize: 30
        tooltip: GameMode.active ? "Juego y VRAM · modo juego activo" : "Juego y VRAM"
        background: GameMode.active ? Theme.alpha(Theme.accent, 0.4) : Theme.alpha(Theme.overlay, hovered || Panels.current === "games" ? 0.14 : 0)
        onClicked: Panels.toggle("games", root.barWindow.screen.name)
        Icon { anchors.centerIn: parent; name: "gamepad" }
    }

    // ---------- bandeja de archivos ----------
    BarButton {
        visible: FileTray.files.length > 0
        visualSize: 30
        visualWidth: Config.verticalBar ? visualSize : filesText.implicitWidth + 14
        background: Theme.alpha(Theme.overlay, hovered || IslandState.filesOpen ? 0.14 : 0)
        tooltip: "Bandeja de archivos"
        onClicked: IslandState.filesOpen = !IslandState.filesOpen
        Text {
            id: filesText
            anchors.centerIn: parent
            text: "⧉ " + FileTray.files.length
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    // ---------- distribución de teclado ----------
    // Clic = siguiente (igual que Mod+Espacio). Con una sola no se muestra.
    BarButton {
        id: layoutButton
        // Nombres largos de xkb a etiqueta corta; otros: dos primeras letras.
        readonly property var short_: ({"English (US)": "US", "Spanish (Latin American)": "LATAM"})
        readonly property string code: short_[Niri.layoutName] ?? Niri.layoutName.slice(0, 2).toUpperCase()
        visible: Niri.layoutNames.length > 1
        visualSize: 30
        visualWidth: Config.verticalBar ? visualSize : layoutText.implicitWidth + 14
        background: Theme.alpha(Theme.overlay, hovered ? 0.12 : 0)
        tooltip: "Teclado: " + Niri.layoutName + " · clic para cambiar"
        onClicked: Niri.action("switch-layout", "next")
        Text {
            id: layoutText
            anchors.centerIn: parent
            // En barra vertical caben pocas letras.
            text: Config.verticalBar ? layoutButton.code.slice(0, 2) : layoutButton.code
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    // ---------- volumen ----------
    BarButton {
        visualSize: 30
        visualWidth: Config.verticalBar ? visualSize : volRow.implicitWidth + 14
        background: Theme.alpha(Theme.overlay, hovered ? 0.12 : 0)
        tooltip: "Mezclador · rueda para ajustar · clic central para silenciar"
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                Panels.toggle("mixer", root.barWindow.screen.name);
            else if (mouse.button === Qt.MiddleButton)
                Audio.toggleMute();
        }
        onWheel: wheel => Audio.step(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
        RowLayout {
            id: volRow
            anchors.centerIn: parent
            spacing: 5
            Icon {
                name: Audio.speakerIcon
                color: Audio.muted ? Theme.muted : Theme.text
            }
            Text {
                visible: !Config.verticalBar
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
