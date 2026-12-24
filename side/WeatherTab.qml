// WeatherTab: pestaña Clima del panel lateral (datos reales de Open-Meteo).
//
//   Cabecera   ciudad, hora local, estado, temperatura; fondo animado (WeatherScene)
//   Secciones  Hoy / Semana / Aire y viento / Sol y luna, cada una en su archivo.
//              Cuáles se ven: Ajustes > Clima
//   Ciudades   las dos de Config.weather; un clic cambia la que muestra el panel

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
    readonly property var w: Weather.cities[cityIdx]
    readonly property bool ok: w?.ok ?? false
    readonly property bool shown: Panels.current === "side:clima"

    readonly property var sections: [["today", "Hoy"], ["week", "Semana"], ["air", "Aire y viento"], ["sun", "Sol y luna"]]
        .filter(s => Array.from(Config.weather.tabs).includes(s[0]))
    property string picked: "today"
    // Si se apaga la sección que se estaba viendo, se pasa a la primera.
    readonly property string section: sections.some(s => s[0] === picked) ? picked : sections[0]?.[0] ?? ""

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    // Datos más viejos que el intervalo (sin red, p. ej.): avisarlo.
    readonly property bool stale: ok && clock.date.getTime() - w.updated > Weather.everyMs + 10 * 60000

    ColumnLayout {
        id: col
        width: root.width
        spacing: 8

        // ---------- tarjeta grande ----------
        Rectangle {
            id: hero
            Layout.fillWidth: true
            implicitHeight: heroCol.implicitHeight + 24
            radius: 18
            readonly property bool rain: root.ok && Weather.isRain(root.w.current.code)
            readonly property bool night: root.ok && !root.w.current.isDay
            // Colores derivados del tema (oscurecidos para texto blanco).
            readonly property color base: rain ? Theme.colors.secondary : (night ? Theme.colors.primaryContainer : Theme.warm)
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.mix(hero.base, "#000000", 0.55) }
                GradientStop { position: 1; color: Theme.mix(hero.base, "#000000", 0.32) }
            }

            WeatherScene {
                id: scene
                anchors.fill: parent
                city: root.w
                shown: Panels.current === "side:clima"
                mountains: true
                radius: hero.radius
                density: 0.6
                fps: 30
            }
            // Velo oscuro para que el texto blanco se lea sobre cielos claros.
            Rectangle {
                anchors.fill: parent
                radius: hero.radius
                visible: scene.available
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.28) }
                    GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.42) }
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
                            : root.stale ? "sin actualizar desde " + Qt.formatDateTime(new Date(root.w.updated), clock.date.getTime() - root.w.updated > 43200000 ? "dd/MM HH:mm" : "HH:mm")
                            : "hora local " + Weather.localTime(root.w, clock.date)
                        color: Qt.rgba(1, 1, 1, 0.95)
                        style: Text.Raised
                        styleColor: Qt.rgba(0, 0, 0, 0.45)
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 6
                    text: root.ok ? Weather.describe(root.w.current.code) : ""
                    color: "white"
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.35)
                    font.family: Theme.font.mono
                    font.pixelSize: 17
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.ok ? root.w.current.temp + "°" : "--°"
                    color: "white"
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.35)
                    font.family: Theme.font.sans
                    font.pixelSize: 68
                    font.weight: Font.Bold
                    lineHeight: 1.05
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.ok && root.w.today !== null
                    text: visible ? "Sensación " + root.w.current.feels + "° · Máx " + root.w.today.max + "° · Mín " + root.w.today.min + "°" : ""
                    color: Qt.rgba(1, 1, 1, 0.92)
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.35)
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                }
            }
        }

        // ---------- secciones ----------
        RowLayout {
            Layout.fillWidth: true
            visible: root.sections.length > 1
            spacing: 4
            Repeater {
                model: root.sections
                delegate: Rectangle {
                    id: t
                    required property var modelData
                    readonly property bool on: root.section === modelData[0]
                    Layout.fillWidth: true
                    Layout.preferredWidth: tl.implicitWidth + 16
                    implicitHeight: Theme.size.hit
                    radius: 22
                    color: on ? Theme.accent : Theme.alpha(Theme.accent, tm.containsMouse ? 0.24 : 0.12)
                    border.width: activeFocus ? 2 : 0
                    border.color: Theme.text
                    activeFocusOnTab: true
                    Accessible.role: Accessible.PageTab
                    Accessible.name: modelData[1]
                    Accessible.selected: on
                    Accessible.onPressAction: root.picked = modelData[0]
                    Keys.onSpacePressed: root.picked = modelData[0]
                    Keys.onReturnPressed: root.picked = modelData[0]
                    Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
                    Text {
                        id: tl
                        anchors.centerIn: parent
                        text: t.modelData[1]
                        color: t.on ? Theme.accentFg : Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 12
                        font.weight: t.on ? Font.Bold : Font.Medium
                    }
                    MouseArea {
                        id: tm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.picked = t.modelData[0]
                    }
                }
            }
        }
        // Solo existe la sección a la vista.
        Loader {
            id: page
            Layout.fillWidth: true
            active: root.ok
            sourceComponent: ({today: todayC, week: weekC, air: airC, sun: sunC})[root.section] ?? null
        }
        Component { id: todayC; WeatherToday { w: root.w } }
        Component { id: weekC; WeatherWeek { w: root.w } }
        Component { id: airC; WeatherAir { w: root.w } }
        Component { id: sunC; WeatherSun { w: root.w; nowMs: clock.date.getTime(); live: root.shown && scene.mode !== "static" } }

        // ---------- ciudades ----------
        WeatherCard {
            title: "Ciudades"
            Repeater {
                model: 2
                delegate: Rectangle {
                    id: chip
                    required property int index
                    readonly property var city: Weather.cities[index]
                    readonly property bool on: root.cityIdx === index
                    // Diferencia con la hora de este equipo.
                    readonly property real gap: city.ok ? (city.offsetSec + clock.date.getTimezoneOffset() * 60) / 3600 : 0
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: 16
                    color: on ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.overlay, cm.containsMouse ? 0.12 : 0.05)
                    border.width: 1
                    border.color: on ? Theme.accent : "transparent"
                    Accessible.role: Accessible.Button
                    Accessible.name: "Ver el clima de " + city.name
                    Accessible.onPressAction: root.cityIdx = index
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10
                        Icon { name: chip.city.ok ? Weather.icon(chip.city.current.code, chip.city.current.isDay) : "cloud"; size: 24; color: Theme.accent }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: chip.city.name; color: Theme.text; font.family: Theme.font.sans; font.pixelSize: 13; font.weight: Font.Bold }
                            WeatherText { Layout.fillWidth: true; elide: Text.ElideRight; text: chip.city.ok ? Weather.describe(chip.city.current.code) : "cargando…" }
                        }
                        ColumnLayout {
                            spacing: 1
                            Text { Layout.alignment: Qt.AlignRight; text: chip.city.ok ? chip.city.current.temp + "°" : "--°"; color: Theme.text; font.family: Theme.font.sans; font.pixelSize: 17; font.weight: Font.Bold }
                            WeatherText {
                                Layout.alignment: Qt.AlignRight
                                mono: true
                                text: chip.city.ok ? Weather.localTime(chip.city, clock.date) + " · " + (chip.gap === 0 ? "aquí" : (chip.gap > 0 ? "+" : "−") + String(Math.abs(chip.gap)).replace(".", ",") + " h") : ""
                            }
                        }
                    }
                    MouseArea {
                        id: cm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.cityIdx = chip.index;
                            root.contentY = 0;
                        }
                    }
                }
            }
        }
    }
}
