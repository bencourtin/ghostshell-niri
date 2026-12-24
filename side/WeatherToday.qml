// WeatherToday: pestaña Hoy. Una frase con consejos y ocho datos en dos columnas.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components
import "../services/WeatherCalc.js" as Calc

ColumnLayout {
    id: root
    property var w
    readonly property var c: w.current
    spacing: 8

    readonly property var tiles: {
        const uv = Calc.uvLevel(c.uv), band = Calc.uvBand(w.dayHours), mm = w.today?.mm ?? 0;
        const miles = Weather.windU === "mph";
        const far = miles ? c.visibility / 1.609344 : c.visibility;
        const air = c.aqi === null ? null : Calc.aqiLevel(c.aqi);
        return [
            {icon: "drop", label: "Humedad", value: c.humidity, unit: "%", sub: "Punto de rocío " + c.dew + "°"},
            {icon: "sun", label: "Índice UV", value: Math.round(c.uv), unit: uv.name,
                sub: band ? "Alto de " + Calc.clock(band.from * 60) + " a " + Calc.clock(band.to * 60) : "Hoy no llega a alto",
                bar: "uv", mark: Math.min(1, c.uv / 12)},
            {icon: "wind", label: "Viento", value: Calc.num(c.wind), unit: Weather.windUnit + " " + Calc.direction(c.windDir)[0], sub: "Ráfagas de " + Calc.num(c.gusts) + " " + Weather.windUnit},
            {icon: "gauge", label: "Presión", value: c.pressure, unit: Weather.pressureUnit, sub: c.trend},
            {icon: "eye", label: "Visibilidad", value: far < 10 ? Calc.num(far.toFixed(1)) : Math.round(far), unit: miles ? "mi" : "km", sub: Calc.visibilityText(c.visibility)},
            {icon: "rain", label: "Lluvia", value: w.today?.rain ?? 0, unit: "%", sub: mm >= 0.1 ? Calc.num(mm.toFixed(1)) + " mm en el día" : "Sin precipitación hoy"},
            air ? {icon: "fan", label: "Aire", value: c.aqi, unit: "AQI", sub: air.name + (c.pm25 !== null ? " · PM2.5 " + Math.round(c.pm25) : ""), bar: "aqi", mark: Math.min(1, c.aqi / 200)}
                : {icon: "fan", label: "Aire", value: "–", unit: "", sub: "Sin datos del aire"},
            {icon: "cloud", label: "Nubosidad", value: c.clouds, unit: "%", sub: Calc.cloudText(c.clouds)}
        ];
    }

    WeatherCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Icon { Layout.alignment: Qt.AlignTop; name: "info"; size: 18; color: Theme.accent }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: root.w.summary
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                lineHeight: 1.2
            }
        }
        Flow {
            Layout.fillWidth: true
            visible: root.w.advice.length > 0
            spacing: 6
            Repeater {
                model: root.w.advice
                delegate: Rectangle {
                    required property var modelData
                    height: 28
                    width: tip.implicitWidth + 20
                    radius: 14
                    color: Theme.alpha(Theme.accent, 0.18)
                    Row {
                        id: tip
                        anchors.centerIn: parent
                        spacing: 6
                        Icon { name: modelData[0]; size: 14; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                        WeatherText { text: modelData[1]; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 8
        rowSpacing: 8
        uniformCellWidths: true
        Repeater {
            model: root.tiles
            delegate: Card {
                id: tile
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 86
                radius: 16
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.18)
                Accessible.role: Accessible.StaticText
                Accessible.name: modelData.label + ": " + modelData.value + " " + modelData.unit + ". " + modelData.sub
                Row {
                    x: 12; y: 9
                    spacing: 7
                    Icon { name: tile.modelData.icon; size: 15; color: Theme.accent }
                    WeatherText { text: tile.modelData.label }
                }
                Row {
                    x: 12; y: 28
                    spacing: 6
                    Text {
                        id: big
                        text: tile.modelData.value
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 21
                        font.weight: Font.Bold
                    }
                    WeatherText { text: tile.modelData.unit; anchors.baseline: big.baseline }
                }
                WeatherText { x: 12; y: 56; width: parent.width - 20; elide: Text.ElideRight; text: tile.modelData.sub }
                // Colores con significado: no siguen al tema.
                Rectangle {
                    visible: tile.modelData.bar !== undefined
                    x: 12; y: 75
                    width: parent.width - 24
                    height: 5
                    radius: 3
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.1; color: Calc.GREEN }
                        GradientStop { position: 0.38; color: Calc.YELLOW }
                        GradientStop { position: 0.62; color: Calc.ORANGE }
                        GradientStop { position: 0.85; color: Calc.RED }
                        GradientStop { position: 1; color: tile.modelData.bar === "uv" ? Calc.VIOLET : Calc.RED }
                    }
                    Rectangle {
                        x: (parent.width - width) * (tile.modelData.mark ?? 0)
                        y: -3
                        width: 5; height: 11; radius: 2
                        color: "white"
                        border.width: 1
                        border.color: Qt.rgba(0, 0, 0, 0.5)
                    }
                }
            }
        }
    }
}
