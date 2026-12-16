// GameMenu: menú del botón de mando en la bandeja (mockup "Juego y VRAM").
//
//   juegos      íconos de Steam; clic = jugar, clic derecho = fijar primero
//   modo juego  interruptor; "Opciones" abre el detalle en la isla
//   VRAM        uso, descargar / volver a cargar el modelo, "Detalle"
//   pie         temperaturas y descarga; clic = dashboard > Rendimiento

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 8
    width: 280

    readonly property real used: SysStats.gpu?.memUsed ?? 0
    readonly property real total: SysStats.gpu?.memTotal ?? 0
    function gb(mb: real): string {
        return (mb / 1024).toFixed(1).replace(".", ",");
    }
    readonly property var pinned: Games.list.find(g => g.id === Config.games.pinned) ?? null

    property var hovered: null    // juego bajo el puntero

    component Link: Item {
        id: link
        property string label
        property bool available: true
        signal clicked
        implicitHeight: Theme.size.hit
        property bool arrow: false
        implicitWidth: linkText.implicitWidth + (arrow ? 36 : 20)
        opacity: available ? 1 : 0.45
        Text {
            id: linkText
            anchors.verticalCenter: parent.verticalCenter
            text: link.label
            color: Theme.accent
            font.family: Theme.font.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Icon {
            visible: link.arrow
            x: linkText.width + 4
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron-right"
            size: 13
            color: Theme.accent
        }
        MouseArea {
            anchors.fill: parent
            enabled: link.available
            cursorShape: Qt.PointingHandCursor
            onClicked: link.clicked()
        }
    }

    // ---------- juegos ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: games.implicitHeight + 16
        Column {
            id: games
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 4
            Flow {
                width: parent.width
                spacing: 8
                Repeater {
                    model: Games.list
                    delegate: Rectangle {
                        id: game
                        required property var modelData
                        width: Theme.size.hit
                        height: Theme.size.hit
                        radius: 14
                        color: Theme.alpha(Theme.overlay, area.containsMouse ? 0.14 : 0)
                        border.width: 2
                        border.color: modelData.id === Config.games.pinned ? Theme.accent : "transparent"
                        scale: area.pressed ? 0.94 : 1
                        Image {
                            id: art
                            anchors.centerIn: parent
                            width: 32
                            height: 32
                            sourceSize: Qt.size(64, 64)
                            source: Games.icon(game.modelData.id)
                        }
                        // Sin ícono: la inicial.
                        Text {
                            anchors.centerIn: parent
                            visible: art.status === Image.Error
                            text: game.modelData.name.charAt(0)
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.bold: true
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onContainsMouseChanged: {
                                if (containsMouse)
                                    root.hovered = game.modelData;
                                else if (root.hovered?.id === game.modelData.id)
                                    root.hovered = null;
                            }
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton)
                                    Games.pin(game.modelData.id);
                                else
                                    Games.launch(game.modelData.id);
                            }
                        }
                    }
                }
            }
            // Nombre del juego bajo el puntero o, si no, el fijado.
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: Games.starting ? "abriendo " + (Games.names[Games.starting] ?? "") + "…"
                    : root.hovered ? root.hovered.name + " · clic derecho: fijar"
                    : Games.list.length === 0 ? "No encontré juegos de Steam"
                    : (root.pinned ? root.pinned.name + " · fijado" : "")
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 10
            }
        }
    }

    // ---------- modo juego ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: 96
        Column {
            x: 12
            y: 4
            width: parent.width - 20
            Item {
                width: parent.width
                height: 48
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: "Modo juego"
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                    Text {
                        text: GameMode.active ? "activo · shell en silencio" : "desactivado"
                        color: Theme.muted
                        font.family: Theme.font.sans
                        font.pixelSize: 11
                    }
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 20
                    radius: 10
                    color: GameMode.active ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
                    Rectangle {
                        width: 16
                        height: 16
                        radius: 8
                        y: 2
                        x: GameMode.active ? 18 : 2
                        color: Theme.surface
                        Behavior on x { NumberAnimation { duration: Theme.anim.fast } }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: GameMode.toggle()
                }
            }
            Link {
                anchors.right: parent.right
                label: "Opciones"
                arrow: true
                onClicked: Panels.open("game", Panels.output)
            }
        }
    }

    // ---------- VRAM ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: vram.implicitHeight + 14
        Column {
            id: vram
            x: 12
            y: 12
            width: parent.width - 20
            spacing: 8
            Item {
                width: parent.width - 4
                height: label.implicitHeight
                Text {
                    id: label
                    text: "VRAM"
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    anchors.right: parent.right
                    text: root.total ? root.gb(root.used) + " de " + Math.round(root.total / 1024) + " GB" : "—"
                    color: Theme.text
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
            }
            Rectangle {
                width: parent.width - 4
                height: 8
                radius: 4
                color: Theme.alpha(Theme.overlay, 0.12)
                Rectangle {
                    width: root.total ? parent.width * root.used / root.total : 0
                    height: 8
                    radius: 4
                    color: Theme.accent
                }
            }
            Item {
                width: parent.width
                height: Theme.size.hit
                Link {
                    readonly property bool canReload: Vram.models.length === 0 && Vram.unloaded.length > 0
                    available: Vram.ollamaUp && (Vram.models.length > 0 || canReload)
                    label: !Vram.ollamaUp ? "Ollama no responde" : (canReload ? "Volver a cargar" : (Vram.models.length ? "Descargar modelo" : "Sin modelo cargado"))
                    onClicked: canReload ? Vram.reload() : Vram.unload()
                }
                Link {
                    anchors.right: parent.right
                    label: "Detalle"
                    arrow: true
                    onClicked: Panels.open("vram", Panels.output)
                }
            }
        }
    }

    // ---------- pie ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: Theme.size.hit
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            component Foot: Text {
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            Foot {
                Layout.fillWidth: true
                text: "CPU " + (Sensors.cpuTemp >= 0 ? Sensors.cpuTemp + "°" : "—")
            }
            Foot {
                Layout.fillWidth: true
                text: "GPU " + (SysStats.gpu ? SysStats.gpu.temp + "°" : "—")
            }
            Row {
                Layout.fillWidth: true
                spacing: 4
                Icon { name: "download"; size: 13; color: Theme.muted }
                Foot { text: SysStats.netDown >= 1048576 ? (SysStats.netDown / 1048576).toFixed(1).replace(".", ",") + " MB/s" : Math.round(SysStats.netDown / 1024) + " KB/s" }
            }
            Icon { name: "chevron-right"; size: 14; color: Theme.accent }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: IslandState.openDash("perf")
        }
    }
}
