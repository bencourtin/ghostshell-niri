// WeatherTab: pestaña Clima del panel lateral (datos reales de Open-Meteo).
//
//   Ciudad          Santiago / Shanghái (Config.weather), con su hora local
//   Tarjeta grande  estado, temperatura, sensación, máx/mín; si llueve, gotas
//                   animadas cayendo (como el mockup)
//   Pronóstico      modos Clima / Aire / Viento; 6 días con su curva
//   Por hora        6 horas desde ahora con su curva

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

Flickable {
    id: root
    clip: true
    contentHeight: col.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    property int cityIdx: 0
    property string mode: "temp"   // temp | air | wind
    readonly property var w: Weather.cities[cityIdx]
    readonly property bool ok: w?.ok ?? false

    // Valores del modo elegido: arriba (día), abajo (mín. o unidad) y por hora.
    readonly property var series: {
        if (!ok)
            return {
                top: [],
                low: null,
                hour: [],
                u: "",
                lowLabel: ""
            };
        if (mode === "air")
            return {
                top: w.days.map(d => d.aqi),
                low: null,
                hour: w.hours.map(h => h.aqi),
                u: "",
                lowLabel: "AQI"
            };
        if (mode === "wind")
            return {
                top: w.days.map(d => d.wind),
                low: null,
                hour: w.hours.map(h => h.wind),
                u: "",
                lowLabel: Weather.windUnit
            };
        return {
            top: w.days.map(d => d.max),
            low: w.days.map(d => d.min),
            hour: w.hours.map(h => h.temp),
            u: "°",
            lowLabel: ""
        };
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    // Datos de hace más de una hora: avisarlo (sin red, p. ej.).
    readonly property bool stale: ok && clock.date.getTime() - w.updated > 3600000

    function dayName(iso: string, i: int): string {
        if (i === 0)
            return "Hoy";
        const d = new Date(iso + "T12:00:00");
        const s = Qt.locale("es_ES").toString(d, "ddd").replace(".", "");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }
    function fmtVal(v): string {
        return v === null || v === undefined ? "–" : v + series.u;
    }

    ColumnLayout {
        id: col
        width: root.width
        spacing: 8

        // ---------- ciudad ----------
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: 2
                delegate: Rectangle {
                    id: chip
                    required property int index
                    readonly property var city: Weather.cities[index]
                    readonly property bool on: root.cityIdx === index
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: info.implicitHeight + 20
                    radius: 16
                    color: on ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.overlay, cm.containsMouse ? 0.12 : 0.07)
                    border.width: 1
                    border.color: on ? Theme.accent : "transparent"
                    Column {
                        id: info
                        x: 12
                        y: 10
                        width: parent.width - 24
                        spacing: 2
                        Text {
                            text: chip.city.name
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                        Text {
                            text: chip.city.ok ? Weather.localTime(chip.city, clock.date) : "--:--"
                            color: Theme.text
                            font.family: Theme.font.mono
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: chip.city.ok ? chip.city.current.temp + "° · " + Weather.describe(chip.city.current.code) : "cargando…"
                            color: Theme.muted
                            font.family: Theme.font.sans
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        id: cm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.cityIdx = chip.index
                    }
                }
            }
        }

        // ---------- tarjeta grande ----------
        Rectangle {
            id: hero
            Layout.fillWidth: true
            implicitHeight: heroCol.implicitHeight + 24
            radius: 18
            clip: true
            readonly property bool rain: root.ok && Weather.isRain(root.w.current.code)
            readonly property bool night: root.ok && !root.w.current.isDay
            // Colores derivados del tema (oscurecidos para texto blanco).
            readonly property color base: rain ? Theme.colors.secondary : (night ? Theme.colors.primaryContainer : Theme.warm)
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.mix(hero.base, "#000000", 0.55) }
                GradientStop { position: 1; color: Theme.mix(hero.base, "#000000", 0.32) }
            }

            // Lluvia: 14 gotas cayendo, cada una a su ritmo.
            Repeater {
                model: hero.rain && Theme.anim.scale > 0 ? 14 : 0
                delegate: Rectangle {
                    required property int index
                    x: (index * 67) % 330 + 8
                    width: 2
                    height: 12
                    radius: 1
                    color: Qt.rgba(0.63, 0.8, 1, 0.55)
                    // t recorre 0..1; el desfase reparte las gotas en la caída.
                    property real t: 0
                    y: -20 + ((t + (index % 7) / 7) % 1) * 220
                    NumberAnimation on t {
                        from: 0
                        to: 1
                        duration: (900 + (index % 4) * 250) * Math.max(Theme.anim.scale, 0.01)
                        loops: Animation.Infinite
                    }
                }
            }

            ColumnLayout {
                id: heroCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 12
                }
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: root.w?.name ?? ""
                        color: "white"
                        font.family: Theme.font.sans
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                    Text {
                        text: !root.ok ? "cargando…"
                            : root.stale ? "sin actualizar desde " + Qt.formatTime(new Date(root.w.updated), "HH:mm")
                            : "hora local " + Weather.localTime(root.w, clock.date)
                        color: Qt.rgba(1, 1, 1, 0.75)
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 6
                    text: root.ok ? Weather.glyph(root.w.current.code, root.w.current.isDay) + "  " + Weather.describe(root.w.current.code) : ""
                    color: "white"
                    font.family: Theme.font.mono
                    font.pixelSize: 17
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.ok ? root.w.current.temp + "°" : "--°"
                    color: "white"
                    font.family: Theme.font.sans
                    font.pixelSize: 68
                    font.weight: Font.Bold
                    lineHeight: 1.05
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.ok
                    text: root.ok ? "Sensación " + root.w.current.feels + "° · Humedad " + root.w.current.humidity + "%" : ""
                    color: Qt.rgba(1, 1, 1, 0.85)
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.ok && root.w.today !== null
                    text: root.ok && root.w.today ? "Máx " + root.w.today.max + "° · Mín " + root.w.today.min + "°" : ""
                    color: Qt.rgba(1, 1, 1, 0.85)
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                }
            }
        }

        // ---------- pronóstico diario ----------
        Card {
            Layout.fillWidth: true
            implicitHeight: daily.implicitHeight + 24
            radius: 18
            ColumnLayout {
                id: daily
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 12
                }
                spacing: 8
                Text {
                    text: "Pronóstico diario"
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.title
                    font.weight: Font.Bold
                }
                // Modos (chips con el segundo acento).
                RowLayout {
                    spacing: 6
                    Repeater {
                        model: [["temp", "Clima"], ["air", "Aire"], ["wind", "Viento"]]
                        delegate: Rectangle {
                            id: m
                            required property var modelData
                            readonly property bool on: root.mode === modelData[0]
                            implicitHeight: Theme.size.hit
                            implicitWidth: mt.implicitWidth + 32
                            radius: 14
                            color: on ? Theme.warm : Theme.alpha(Theme.warm, mma.containsMouse ? 0.22 : 0.14)
                            Text {
                                id: mt
                                anchors.centerIn: parent
                                text: m.modelData[1]
                                color: m.on ? Theme.warmFg : Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                            MouseArea {
                                id: mma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.mode = m.modelData[0]
                            }
                        }
                    }
                }
                // 6 días: columnas de ancho fijo (ancho / cantidad), alineadas
                // con los puntos de la curva de abajo.
                Row {
                    id: dayRow
                    Layout.fillWidth: true
                    Repeater {
                        model: root.ok ? root.w.days : []
                        delegate: ColumnLayout {
                            required property var modelData
                            required property int index
                            width: dayRow.width / Math.max(1, root.w.days.length)
                            spacing: 3
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.dayName(modelData.date, index)
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.date.slice(8, 10) + "/" + modelData.date.slice(5, 7)
                                color: Theme.muted
                                font.family: Theme.font.sans
                                font.pixelSize: 11
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: Weather.glyph(modelData.code, true)
                                color: Theme.text
                                font.family: Theme.font.mono
                                font.pixelSize: 16
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.fmtVal(root.series.top[index])
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                        }
                    }
                }
                LineChart {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    series: [root.series.top, root.series.low]
                    colors: [Theme.warm, Theme.accent]
                    dots: false
                }
                Row {
                    id: lowRow
                    Layout.fillWidth: true
                    Repeater {
                        model: root.ok ? root.w.days.length : 0
                        delegate: Text {
                            required property int index
                            width: lowRow.width / Math.max(1, root.w.days.length)
                            horizontalAlignment: Text.AlignHCenter
                            text: root.series.low ? root.fmtVal(root.series.low[index]) : root.series.lowLabel
                            color: Theme.muted
                            font.family: Theme.font.mono
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }

        // ---------- por hora ----------
        Card {
            Layout.fillWidth: true
            implicitHeight: hourly.implicitHeight + 24
            radius: 18
            ColumnLayout {
                id: hourly
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 12
                }
                spacing: 8
                Text {
                    text: "Por hora"
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.title
                    font.weight: Font.Bold
                }
                Row {
                    id: hourRow
                    Layout.fillWidth: true
                    Repeater {
                        model: root.ok ? root.w.hours : []
                        delegate: ColumnLayout {
                            required property var modelData
                            required property int index
                            width: hourRow.width / Math.max(1, root.w.hours.length)
                            spacing: 3
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.time
                                color: Theme.muted
                                font.family: Theme.font.sans
                                font.pixelSize: 11
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: Weather.glyph(modelData.code, modelData.isDay)
                                color: Theme.text
                                font.family: Theme.font.mono
                                font.pixelSize: 16
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.fmtVal(root.series.hour[index])
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                        }
                    }
                }
                LineChart {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    series: [root.series.hour]
                    colors: [Theme.warm]
                    dots: false
                }
            }
        }
    }
}
