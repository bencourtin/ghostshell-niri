// DashSummary: pestaña Resumen del dashboard (como el mockup).
//
//   fila 1 (90 px):  clima de casa · perfil (avatar, os, wm, tiempo encendido)
//   fila 2 (210 px): reloj vertical · calendario del mes · barras cpu/ram/dsk ·
//                    reproduciendo (con controles)

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 10

    component SummaryCard: Card {
        id: card
        required property int entranceIndex
        property real progress: 1
        opacity: progress
        transform: Translate { y: 4 * (1 - card.progress) }
        SequentialAnimation {
            id: entrance
            PauseAnimation { duration: card.entranceIndex * 45 * Theme.anim.scale }
            NumberAnimation { target: card; property: "progress"; to: 1; duration: Theme.anim.enter; easing.type: Easing.OutCubic }
        }
        Component.onCompleted: if (Theme.anim.scale > 0) {
            progress = 0;
            entrance.start();
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ---------- fila 1 ----------
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 90
        spacing: 10

        // Clima de casa.
        SummaryCard {
            entranceIndex: 0
            id: wcard
            Layout.preferredWidth: 190
            Layout.fillHeight: true
            readonly property var w: Weather.home
            RowLayout {
                anchors.centerIn: parent
                spacing: 14
                Text {
                    text: wcard.w.ok ? Weather.glyph(wcard.w.current.code, wcard.w.current.isDay) : "󰖐"
                    color: Theme.accent
                    font.family: Theme.font.mono
                    font.pixelSize: 34
                }
                ColumnLayout {
                    spacing: 0
                    Text {
                        text: wcard.w.ok ? wcard.w.current.temp + "°C" : "--°C"
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 24
                        font.weight: Font.Bold
                    }
                    Text {
                        text: wcard.w.ok ? Weather.describe(wcard.w.current.code) : "cargando…"
                        color: Theme.muted
                        font.family: Theme.font.sans
                        font.pixelSize: 12
                    }
                }
            }
        }

        // Perfil.
        SummaryCard {
            entranceIndex: 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 16
                Avatar {
                    size: 58
                }
                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: "os  Linux\nwm  " + Session.wmVersion + "\nup  " + SysStats.upText()
                    lineHeight: 1.3
                    color: Theme.text
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
            }
        }
    }

    // ---------- fila 2 ----------
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 210
        spacing: 10

        // Reloj vertical.
        SummaryCard {
            entranceIndex: 2
            Layout.preferredWidth: 64
            Layout.fillHeight: true
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 4
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatTime(clock.date, Config.general.clock24 ? "HH" : "hh")
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 26
                    font.weight: Font.Bold
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "•••"
                    color: Theme.accent
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatTime(clock.date, "mm")
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 26
                    font.weight: Font.Bold
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    text: {
                        const s = Qt.locale("es_ES").toString(clock.date, "ddd d");
                        return s.charAt(0).toUpperCase() + s.slice(1);
                    }
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
            }
        }

        // Calendario del mes.
        SummaryCard {
            entranceIndex: 3
            Layout.preferredWidth: 228
            Layout.fillHeight: true
            MiniCalendar {
                anchors.centerIn: parent
                date: clock.date
            }
        }

        // Barras cpu / ram / disco.
        SummaryCard {
            entranceIndex: 4
            Layout.preferredWidth: 64
            Layout.fillHeight: true
            RowLayout {
                anchors.fill: parent
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                Repeater {
                    id: meters
                    readonly property var rows: [["cpu", SysStats.cpu, Theme.accent], ["ram", SysStats.ramTotal > 0 ? SysStats.ramUsed / SysStats.ramTotal * 100 : 0, Theme.colors.secondary], ["dsk", SysStats.disk, Theme.warm]]
                    model: 3
                    delegate: ColumnLayout {
                        required property int index
                        readonly property var modelData: meters.rows[index]
                        Layout.fillHeight: true
                        spacing: 6
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillHeight: true
                            implicitWidth: 7
                            radius: 4
                            color: Theme.alpha(Theme.overlay, 0.12)
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: 7
                                radius: 4
                                height: parent.height * Math.min(1, modelData[1] / 100)
                                color: modelData[2]
                                Behavior on height {
                                    NumberAnimation {
                                        duration: Theme.anim.slow
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData[0]
                            color: Theme.muted
                            font.family: Theme.font.mono
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }

        // Reproduciendo.
        SummaryCard {
            entranceIndex: 5
            id: pcard
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property var p: Media.selected
            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - 16
                spacing: 6
                AlbumArt {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 78
                    Layout.preferredHeight: 78
                    circle: true
                    player: pcard.p
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: pcard.p ? (pcard.p.trackTitle || pcard.p.identity) : "Nada sonando"
                    elide: Text.ElideRight
                    color: Theme.warm
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    visible: text !== ""
                    text: pcard.p?.trackArtist ?? ""
                    elide: Text.ElideRight
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 0
                    RoundIconButton {
                        icon: "prev"
                        iconSize: 13
                        available: pcard.p?.canGoPrevious ?? false
                        onClicked: pcard.p.previous()
                    }
                    RoundIconButton {
                        icon: pcard.p?.isPlaying ? "pause" : "play"
                        iconSize: 13
                        available: pcard.p?.canTogglePlaying ?? false
                        onClicked: pcard.p.togglePlaying()
                    }
                    RoundIconButton {
                        icon: "next"
                        iconSize: 13
                        available: pcard.p?.canGoNext ?? false
                        onClicked: pcard.p.next()
                    }
                }
            }
        }
    }
}
