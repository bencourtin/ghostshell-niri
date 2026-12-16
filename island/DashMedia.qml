// DashMedia: pestaña Media del dashboard.
//
//   izquierda  visualizador circular: 48 barras alrededor de la carátula,
//              con los niveles reales de cava (solo corre con esta pestaña
//              abierta y algo sonando)
//   centro     título, artista, álbum, anterior/reproducir/siguiente,
//              progreso, traer ventana, menú de reproductores, cerrar
//   derecha    GIF opcional (Config.dashboard.gif)

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.services
import qs.components

RowLayout {
    id: root
    spacing: 12

    readonly property MprisPlayer p: Media.selected
    // Algunos reproductores (Firefox) no informan la duración: sin ella no hay
    // barra de progreso real, así que se oculta en vez de inventarla.
    readonly property bool hasLength: (p?.lengthSupported ?? false) && p.length > 0

    property bool menuOpen: false

    // Cava solo mientras esta pestaña existe y suena algo.
    Binding {
        target: Cava
        property: "active"
        value: root.p?.isPlaying ?? false
    }
    Component.onDestruction: Cava.active = false

    // La posición de MPRIS no se actualiza sola.
    Timer {
        running: root.p?.isPlaying ?? false
        interval: 1000
        repeat: true
        onTriggered: root.p.positionChanged()
    }

    // ---------- visualizador ----------
    Item {
        Layout.preferredWidth: 170
        Layout.preferredHeight: 170
        Layout.alignment: Qt.AlignVCenter

        Repeater {
            model: 48
            delegate: Rectangle {
                required property int index
                readonly property real level: Cava.levels[index] ?? 0
                // Barra de 4 px que sale desde el borde de la carátula hacia afuera.
                width: 4
                height: 6 + level / 100 * 22
                radius: 2
                color: Theme.warm
                opacity: root.p?.isPlaying ? 1 : 0.4
                x: 85 - 2
                y: 85 - 62 - height
                transform: Rotation {
                    origin.x: 2
                    origin.y: 62 + height
                    angle: index * 7.5
                }
                Behavior on height {
                    NumberAnimation {
                        duration: 60
                    }
                }
            }
        }
        AlbumArt {
            x: 29
            y: 29
            width: 112
            height: 112
            circle: true
            player: root.p
        }
    }

    // ---------- controles ----------
    ColumnLayout {
        Layout.preferredWidth: 206
        Layout.maximumWidth: 206
        Layout.alignment: Qt.AlignVCenter
        spacing: 6

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.p ? (root.p.trackTitle || root.p.identity) : "Nada sonando"
            elide: Text.ElideRight
            color: Theme.warm
            font.family: Theme.font.sans
            font.pixelSize: 15
            font.weight: Font.Bold
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.p?.trackArtist ?? ""
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 12
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            visible: text !== ""
            text: root.p?.trackAlbum ?? ""
            elide: Text.ElideRight
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 12
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6
            RoundIconButton {
                icon: "prev"
                tooltip: "Anterior"
                available: root.p?.canGoPrevious ?? false
                onClicked: root.p.previous()
            }
            RoundIconButton {
                icon: root.p?.isPlaying ? "pause" : "play"
                tooltip: root.p?.isPlaying ? "Pausar" : "Reproducir"
                filledBg: Theme.accent
                iconColor: Theme.accentFg
                available: root.p?.canTogglePlaying ?? false
                onClicked: root.p.togglePlaying()
            }
            RoundIconButton {
                icon: "next"
                tooltip: "Siguiente"
                available: root.p?.canGoNext ?? false
                onClicked: root.p.next()
            }
        }
        // Progreso.
        Rectangle {
            visible: root.hasLength
            Layout.fillWidth: true
            implicitHeight: 5
            radius: 3
            color: Theme.alpha(Theme.overlay, 0.14)
            Rectangle {
                width: (root.p && root.p.length > 0) ? parent.width * Math.min(1, root.p.position / root.p.length) : 0
                height: 5
                radius: 3
                color: Theme.warm
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                enabled: root.p?.canSeek ?? false
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: mouse => root.p.position = Math.max(0, Math.min(1, (mouse.x - 8) / (width - 16))) * root.p.length
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: Media.fmt(root.p?.position ?? 0)
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: root.hasLength ? Media.fmt(root.p.length) : "sin duración"
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
        }
        // Traer ventana · reproductor · cerrar.
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4
            RoundIconButton {
                icon: "window"
                tooltip: "Traer la ventana del reproductor"
                available: root.p?.canRaise ?? false
                onClicked: {
                    root.p.raise();
                    IslandState.closeDash();
                }
            }
            // Selector de reproductor: abre la lista hacia arriba.
            Rectangle {
                id: chip
                implicitWidth: 110
                implicitHeight: Theme.size.hit
                radius: 14
                border.width: 1
                border.color: Theme.accent
                color: Theme.alpha(Theme.accent, sel.containsMouse ? 0.22 : 0.14)
                RowLayout {
                    anchors.centerIn: parent
                    width: parent.width - 16
                    spacing: 8
                    Rectangle {
                        implicitWidth: 7
                        implicitHeight: 7
                        radius: 4
                        color: root.p?.isPlaying ? Theme.accent : Theme.muted
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.p?.identity ?? "—"
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: Theme.font.body
                        font.weight: Font.Medium
                    }
                    Icon {
                        visible: Media.players.length > 1
                        name: root.menuOpen ? "chevron-down" : "chevron-up"
                        size: 14
                        color: Theme.muted
                    }
                }
                MouseArea {
                    id: sel
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: Media.players.length > 1
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.menuOpen = !root.menuOpen
                }
                Rectangle {
                    visible: root.menuOpen && Media.players.length > 1
                    width: chip.width
                    height: entries.implicitHeight + 8
                    y: -height - 4
                    z: 3
                    radius: 14
                    color: Theme.surface2
                    border.width: 1
                    border.color: Theme.alpha(Theme.overlay, 0.18)
                    Column {
                        id: entries
                        x: 4
                        y: 4
                        width: parent.width - 8
                        Repeater {
                            model: root.menuOpen ? Media.players : []
                            delegate: Rectangle {
                                id: entry
                                required property var modelData
                                readonly property bool current: modelData === root.p
                                width: entries.width
                                height: Theme.size.hit
                                radius: 10
                                color: Theme.alpha(Theme.accent, current ? 0.18 : (pick.containsMouse ? 0.1 : 0))
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8
                                    Rectangle {
                                        implicitWidth: 7
                                        implicitHeight: 7
                                        radius: 4
                                        color: entry.modelData.isPlaying ? Theme.accent : Theme.muted
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: entry.modelData.identity
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: Theme.text
                                        font.family: Theme.font.sans
                                        font.pixelSize: Theme.font.body
                                        font.weight: Font.Medium
                                    }
                                }
                                MouseArea {
                                    id: pick
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Media.selectedId = entry.modelData.dbusName;
                                        root.menuOpen = false;
                                    }
                                }
                            }
                        }
                    }
                }
            }
            RoundIconButton {
                icon: "close"
                tooltip: "Cerrar el reproductor"
                available: root.p?.canQuit ?? false
                onClicked: root.p.quit()
            }
        }
    }

    // ---------- GIF opcional ----------
    Card {
        Layout.fillWidth: true
        Layout.preferredHeight: 130
        Layout.alignment: Qt.AlignVCenter
        clip: true
        AnimatedImage {
            anchors.fill: parent
            anchors.margins: 6
            visible: Config.dashboard.gif !== ""
            source: Config.dashboard.gif !== "" ? "file://" + Config.dashboard.gif : ""
            fillMode: Image.PreserveAspectFit
            playing: visible
        }
        Text {
            anchors.fill: parent
            anchors.margins: 10
            visible: Config.dashboard.gif === ""
            text: "Tu GIF\n(dashboard.gif en config.json)"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
    }
}
