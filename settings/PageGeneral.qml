import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageGeneral: idioma, hora, unidades, ciudad del clima, inicio, avisos.
// Cada fila pasa al siguiente valor con un clic y se guarda en config.json.

ColumnLayout {
    spacing: 12

    Section {
        title: "Opciones"
        OptionRow {
            name: "Idioma"
            value: "Español"
            available: false
            tooltip: "Por ahora el shell solo está en español"
        }
        OptionRow {
            name: "Formato de hora"
            value: Config.general.clock24 ? "24 h" : "12 h"
            onClicked: Config.general.clock24 = !Config.general.clock24
        }
        OptionRow {
            name: "Unidades"
            value: Config.general.units === "metric" ? "métricas" : "imperiales"
            tooltip: "Clima en °C y km/h, o °F y mph"
            onClicked: Config.general.units = Config.general.units === "metric" ? "imperial" : "metric"
        }
        OptionRow {
            name: "Ciudad del clima"
            value: Config.weather.city
            tooltip: "Clic: intercambiar con la segunda ciudad (" + Config.weather.city2 + "). Otras ciudades: weather en config.json"
            onClicked: {
                const w = Config.weather;
                const c = [w.city, w.latitude, w.longitude];
                w.city = w.city2;
                w.latitude = w.latitude2;
                w.longitude = w.longitude2;
                w.city2 = c[0];
                w.latitude2 = c[1];
                w.longitude2 = c[2];
            }
        }
        OptionRow {
            name: "Iniciar con niri"
            value: "no"
            available: false
            tooltip: "Requiere agregar spawn-at-startup en ~/.config/niri/config.kdl (con tu aprobación)"
        }
        OptionRow {
            name: "Avisos visibles"
            value: Config.general.notifSeconds === 0 ? "hasta cerrar" : Config.general.notifSeconds + " s"
            onClicked: {
                const steps = [5, 10, 0];
                Config.general.notifSeconds = steps[(steps.indexOf(Config.general.notifSeconds) + 1) % steps.length];
            }
        }
    }
}
