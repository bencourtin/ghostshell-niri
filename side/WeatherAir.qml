// WeatherAir: pestaña Aire y viento. Medidor de AQI con contaminantes, y brújula
// con las próximas 12 horas de viento.

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.services
import qs.components
import "../services/WeatherCalc.js" as Calc

ColumnLayout {
    id: root
    property var w
    readonly property var c: w.current
    readonly property bool hasAir: c.aqi !== null
    readonly property var level: hasAir ? Calc.aqiLevel(c.aqi) : null
    spacing: 8

    WeatherCard {
        title: "Calidad del aire"
        note: "AQI EE. UU."
        WeatherText { visible: !root.hasAir; text: "Sin datos del aire por ahora." }
        RowLayout {
            visible: root.hasAir
            Layout.fillWidth: true
            spacing: 14
            // Semicírculo de 0 a 200: cuatro tramos de 50 y una aguja.
            Item {
                id: gauge
                implicitWidth: 132
                implicitHeight: 76
                Repeater {
                    model: [Calc.GREEN, Calc.YELLOW, Calc.ORANGE, Calc.RED]
                    delegate: Shape {
                        required property color modelData
                        required property int index
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: modelData
                            strokeWidth: 11
                            fillColor: "transparent"
                            capStyle: ShapePath.FlatCap
                            PathAngleArc { centerX: 66; centerY: 68; radiusX: 56; radiusY: 56; startAngle: 180 + index * 45 + 1; sweepAngle: 43 }
                        }
                    }
                }
                Rectangle {
                    x: 66 - width; y: 66
                    width: 44; height: 4; radius: 2
                    color: Theme.text
                    transformOrigin: Item.Right
                    rotation: 180 * Math.min(200, root.c.aqi ?? 0) / 200
                }
                Rectangle { x: 60; y: 62; width: 12; height: 12; radius: 6; color: Theme.text }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: root.c.aqi ?? ""
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 30
                    font.weight: Font.Bold
                }
                // Texto oscuro sobre el color: se lee igual en claro y en oscuro.
                Rectangle {
                    implicitWidth: levelText.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: root.level?.color ?? "transparent"
                    WeatherText { id: levelText; anchors.centerIn: parent; text: root.level?.name ?? ""; color: "#161616"; font.weight: Font.Bold }
                }
            }
        }
        WeatherText { visible: root.hasAir; Layout.fillWidth: true; wrapMode: Text.Wrap; text: root.level?.tip ?? "" }
        Repeater {
            // [nombre, valor, máximo de la barra]
            model: root.hasAir ? [["PM2.5", root.c.pm25, 60], ["PM10", root.c.pm10, 100], ["Ozono", root.c.o3, 120], ["NO₂", root.c.no2, 100]].filter(p => p[1] !== null) : []
            delegate: RowLayout {
                id: pol
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                WeatherText { Layout.preferredWidth: 44; text: pol.modelData[0] }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.alpha(Theme.overlay, 0.12)
                    Rectangle { width: parent.width * Math.min(1, pol.modelData[1] / pol.modelData[2]); height: 6; radius: 3; color: Theme.accent }
                }
                WeatherText { Layout.preferredWidth: 70; horizontalAlignment: Text.AlignRight; mono: true; color: Theme.text; text: Math.round(pol.modelData[1]) + " µg/m³" }
            }
        }
    }

    WeatherCard {
        id: windCard
        title: "Viento"
        readonly property var next: root.w.hours.slice(0, 12)
        readonly property real peak: Math.max(20, ...next.map(h => Math.max(h.gustsKmh, h.windKmh)))
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Item {
                implicitWidth: 104
                implicitHeight: 104
                Rectangle { anchors.fill: parent; radius: 52; color: "transparent"; border.width: 2; border.color: Theme.alpha(Theme.overlay, 0.25) }
                Repeater {
                    model: ["N", "E", "S", "O"]
                    delegate: WeatherText {
                        required property string modelData
                        required property int index
                        x: 52 + 40 * Math.sin(index * Math.PI / 2) - width / 2
                        y: 52 - 40 * Math.cos(index * Math.PI / 2) - height / 2
                        text: modelData
                        color: Theme.text
                    }
                }
                // windDir es de dónde viene; la flecha apunta hacia dónde va.
                Shape {
                    anchors.fill: parent
                    rotation: root.c.windDir + 180
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.accent; strokeWidth: 4; capStyle: ShapePath.RoundCap; fillColor: "transparent"
                        PathSvg { path: "M52 74V36" }
                    }
                    ShapePath {
                        strokeColor: Theme.accent; strokeWidth: 3; joinStyle: ShapePath.RoundJoin; fillColor: Theme.accent
                        PathSvg { path: "M52 27L45 39H59Z" }
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Row {
                    spacing: 6
                    Text { id: speed; text: Calc.num(root.c.wind); color: Theme.text; font.family: Theme.font.sans; font.pixelSize: 26; font.weight: Font.Bold }
                    WeatherText { anchors.baseline: speed.baseline; text: Weather.windUnit }
                }
                WeatherText { Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 12; text: Calc.direction(root.c.windDir)[1] + " · ráfagas " + Calc.num(root.c.gusts) }
                WeatherText { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Theme.text; text: Calc.windText(root.c.windKmh, root.c.gustsKmh) }
            }
        }
        // Detrás, la ráfaga; delante, la velocidad media.
        Row {
            id: bars
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            spacing: 4
            Repeater {
                model: windCard.next
                delegate: Item {
                    id: bar
                    required property var modelData
                    width: (bars.width - 44) / 12
                    height: 54
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(3, 54 * bar.modelData.gustsKmh / windCard.peak); radius: 5; color: Theme.alpha(Theme.accent, 0.28) }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(3, 54 * bar.modelData.windKmh / windCard.peak); radius: 5; color: Theme.accent }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            WeatherText { mono: true; font.pixelSize: 10; text: "ahora" }
            WeatherText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; mono: true; font.pixelSize: 10; text: "+6 h" }
            WeatherText { mono: true; font.pixelSize: 10; text: "+11 h" }
        }
    }
}
