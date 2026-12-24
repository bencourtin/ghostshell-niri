// WeatherWeek: pestaña Semana. Siete días con su rango y las próximas 24 horas.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components
import "../services/WeatherCalc.js" as Calc

ColumnLayout {
    id: root
    property var w
    spacing: 8

    readonly property color rainColor: Theme.light ? "#0b6fa8" : "#7fd0ff"
    // Escala común de los rangos: 10 a 36 °C, más ancha si la semana se sale.
    readonly property real low: Math.min(10, ...w.days.map(d => d.minC))
    readonly property real high: Math.max(36, ...w.days.map(d => d.maxC))

    function dayName(iso: string, i: int): string {
        if (i === 0)
            return "Hoy";
        const s = Qt.locale("es_ES").toString(new Date(iso + "T12:00:00"), "ddd").replace(".", "");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    WeatherCard {
        title: "Próximos días"
        note: "lluvia · mín · máx"
        Repeater {
            model: root.w.days
            delegate: RowLayout {
                id: day
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                spacing: 8
                Column {
                    Layout.preferredWidth: 40
                    Text {
                        text: root.dayName(day.modelData.date, day.index)
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                    WeatherText { mono: true; font.pixelSize: 10; text: day.modelData.date.slice(8, 10) + "/" + day.modelData.date.slice(5, 7) }
                }
                Icon { name: Weather.icon(day.modelData.code, true); size: 22; color: Theme.accent }
                WeatherText { Layout.preferredWidth: 34; mono: true; color: root.rainColor; text: day.modelData.rain + "%" }
                WeatherText { Layout.preferredWidth: 28; horizontalAlignment: Text.AlignRight; mono: true; font.pixelSize: 12; text: day.modelData.min + "°" }
                Rectangle {
                    id: track
                    Layout.fillWidth: true
                    implicitHeight: 7
                    radius: 4
                    color: Theme.alpha(Theme.overlay, 0.12)
                    Rectangle {
                        readonly property real span: root.high - root.low
                        x: track.width * (day.modelData.minC - root.low) / span
                        width: Math.max(7, track.width * (day.modelData.maxC - day.modelData.minC) / span)
                        height: parent.height
                        radius: 4
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#74d4ff" }
                            GradientStop { position: 0.5; color: Theme.accent }
                            GradientStop { position: 1; color: "#ffb347" }
                        }
                    }
                }
                WeatherText { Layout.preferredWidth: 30; mono: true; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.text; text: day.modelData.max + "°" }
            }
        }
    }

    WeatherCard {
        id: hourly
        readonly property int colW: 46
        function page(dir: int) {
            slide.to = Math.max(0, Math.min(strip.contentWidth - strip.width, strip.contentX + dir * colW * 5));
            slide.restart();
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Por hora"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.title
                font.weight: Font.Bold
            }
            WeatherText { Layout.fillWidth: true; mono: true; font.pixelSize: 10; elide: Text.ElideRight; text: "° · lluvia % · " + Weather.windUnit }
            RoundIconButton { icon: "chevron-left"; tooltip: "Horas anteriores"; available: strip.contentX > 0; onClicked: hourly.page(-1) }
            RoundIconButton { icon: "chevron-right"; tooltip: "Horas siguientes"; available: strip.contentX < strip.contentWidth - strip.width - 1; onClicked: hourly.page(1) }
        }
        // 24 horas: se arrastra de lado o con las flechas. La rueda sigue
        // moviendo el panel entero.
        Flickable {
            id: strip
            Layout.fillWidth: true
            implicitHeight: 176
            clip: true
            contentWidth: hourly.colW * root.w.hours.length
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            NumberAnimation { id: slide; target: strip; property: "contentX"; duration: Theme.anim.enter; easing.type: Easing.OutCubic }
            LineChart {
                width: strip.contentWidth
                height: 48
                series: [root.w.hours.map(h => h.tempC)]
                colors: [Theme.accent]
                fill: 0.14
            }
            Row {
                y: 52
                Repeater {
                    model: root.w.hours
                    delegate: Column {
                        id: hour
                        required property var modelData
                        required property int index
                        width: hourly.colW
                        spacing: 4
                        WeatherText { width: parent.width; horizontalAlignment: Text.AlignHCenter; mono: true; font.pixelSize: 10; text: hour.index === 0 ? "ahora" : hour.modelData.time }
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.icon(hour.modelData.code, hour.modelData.isDay); size: 20; color: Theme.accent }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: hour.modelData.temp + "°"
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 12; height: 24; radius: 6
                            color: Theme.alpha(Theme.overlay, 0.12)
                            Rectangle {
                                anchors.bottom: parent.bottom
                                visible: hour.modelData.rain > 0
                                width: parent.width
                                height: Math.max(4, parent.height * hour.modelData.rain / 100)
                                radius: 6
                                color: root.rainColor
                            }
                        }
                        WeatherText { width: parent.width; horizontalAlignment: Text.AlignHCenter; mono: true; font.pixelSize: 10; color: root.rainColor; text: hour.modelData.rain + "%" }
                        WeatherText { width: parent.width; horizontalAlignment: Text.AlignHCenter; mono: true; font.pixelSize: 10; text: Calc.num(hour.modelData.wind) }
                    }
                }
            }
        }
    }
}
