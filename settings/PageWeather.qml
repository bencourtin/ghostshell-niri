import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageWeather: Ajustes > Clima. Ciudades, unidades, secciones del panel y cada
// cuánto se pide. La animación del cielo sigue en Barra e islas.

ColumnLayout {
    id: root
    spacing: 12

    // ---------- buscar una ciudad ----------
    // Solo al pulsar Intro: se manda el nombre escrito a Open-Meteo, el mismo
    // servicio del clima. `slot` es la ciudad que se cambia (0 = casa).
    property int slot: -1
    property var found: []
    property string note: ""
    property int asked: 0
    function search(name: string) {
        const q = name.trim();
        if (q.length < 2)
            return;
        const id = ++asked;
        found = [];
        note = "Buscando…";
        Weather.get("https://geocoding-api.open-meteo.com/v1/search?count=6&language=es&name=" + encodeURIComponent(q), data => {
            if (!root || id !== root.asked)
                return;     // llegó tarde: ya hay otra búsqueda
            root.found = data?.results ?? [];
            root.note = !data ? "No se pudo buscar. Revisa la conexión." : root.found.length ? "" : "Ninguna ciudad con ese nombre.";
        });
    }
    function choose(c) {
        const w = Config.weather;
        // Coordenadas y nombre juntos; Weather agrupa los cambios en una consulta.
        if (slot === 0) {
            w.city = c.name;
            w.latitude = c.latitude;
            w.longitude = c.longitude;
        } else {
            w.city2 = c.name;
            w.latitude2 = c.latitude;
            w.longitude2 = c.longitude;
        }
        slot = -1;
        found = [];
    }

    component Caption: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Theme.muted
        font.family: Theme.font.sans
        font.pixelSize: 11
    }

    Section {
        title: "Ciudades"
        Repeater {
            model: [["Principal", Config.weather.city], ["Segunda", Config.weather.city2]]
            delegate: OptionRow {
                required property var modelData
                required property int index
                name: modelData[0]
                value: modelData[1]
                valueIcon: "edit"
                tooltip: index === 0 ? "La de la barra, la isla y la luz nocturna" : "La otra ciudad del panel"
                onClicked: {
                    root.slot = root.slot === index ? -1 : index;
                    root.found = [];
                    root.note = "";
                }
            }
        }
        Rectangle {
            visible: root.slot >= 0
            Layout.fillWidth: true
            implicitHeight: Theme.size.hit
            radius: 22
            color: Theme.alpha(Theme.overlay, 0.07)
            border.width: field.activeFocus ? 2 : 1
            border.color: field.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                maximumLength: 80
                Accessible.name: "Buscar ciudad"
                onVisibleChanged: {
                    text = "";
                    if (visible)
                        forceActiveFocus();
                }
                onAccepted: root.search(text)
                Text {
                    visible: field.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.slot === 0 ? "Ciudad principal e Intro…" : "Segunda ciudad e Intro…"
                    color: Theme.muted
                    font: field.font
                }
            }
        }
        Repeater {
            model: root.slot >= 0 ? root.found : []
            delegate: OptionRow {
                required property var modelData
                name: modelData.name
                value: [modelData.admin1, modelData.country].filter(Boolean).join(", ")
                onClicked: root.choose(modelData)
            }
        }
        Caption { visible: root.slot >= 0 && root.note !== ""; text: root.note }
        OptionRow {
            name: "Intercambiar las dos ciudades"
            valueIcon: "swap"
            onClicked: {
                const w = Config.weather, c = [w.city, w.latitude, w.longitude];
                w.city = w.city2;
                w.latitude = w.latitude2;
                w.longitude = w.longitude2;
                w.city2 = c[0];
                w.latitude2 = c[1];
                w.longitude2 = c[2];
            }
        }
        Caption { text: "Los relojes de la isla y del inicio de sesión no cambian: siguen con Santiago y Shanghái." }
    }

    Section {
        title: "Unidades"
        ChipGroup {
            Layout.fillWidth: true
            options: [["c", "°C"], ["f", "°F"]]
            current: Weather.tempU
            onPicked: v => Config.weather.tempUnit = v
        }
        ChipGroup {
            Layout.fillWidth: true
            options: [["kmh", "km/h"], ["ms", "m/s"], ["mph", "mph"]]
            current: Weather.windU
            onPicked: v => Config.weather.windUnit = v
        }
        ChipGroup {
            Layout.fillWidth: true
            options: [["hpa", "hPa"], ["mmhg", "mmHg"]]
            current: Weather.pressureU
            onPicked: v => Config.weather.pressureUnit = v
        }
    }

    Section {
        title: "Secciones del panel"
        ChipGroup {
            Layout.fillWidth: true
            options: [["today", "Hoy"], ["week", "Semana"], ["air", "Aire y viento"], ["sun", "Sol y luna"]]
            multi: true
            current: Array.from(Config.weather.tabs)
            onPicked: v => {
                const now = Array.from(Config.weather.tabs);
                const next = now.includes(v) ? now.filter(t => t !== v) : now.concat(v);
                if (next.length)        // siempre queda al menos una
                    Config.weather.tabs = next;
            }
        }
    }

    Section {
        title: "Actualizar cada"
        ChipGroup {
            Layout.fillWidth: true
            options: [[15, "15 min"], [30, "30 min"], [60, "1 h"]]
            current: Weather.everyMs / 60000
            onPicked: v => Config.weather.refresh = v
        }
        Caption { text: "Datos de Open-Meteo, sin cuenta ni clave: solo recibe las coordenadas de las dos ciudades y, si buscas una, su nombre. Sin red se muestra lo último guardado." }
    }
}
