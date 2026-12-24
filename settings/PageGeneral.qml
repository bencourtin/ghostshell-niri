import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.components

// PageGeneral: idioma, hora, inicio, avisos.
// Cada fila pasa al siguiente valor con un clic y se guarda en config.json.

ColumnLayout {
    spacing: 12

    FileView {
        id: niriConfig
        path: Quickshell.env("HOME") + "/.config/niri/config.kdl"
        blockLoading: true
        printErrors: false
    }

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
            name: "Clima: ciudades y unidades"
            value: Config.weather.city
            valueIcon: "chevron-right"
            onClicked: Panels.settingsSection = "weather"
        }
        OptionRow {
            name: "Iniciar con niri"
            // Se lee de la config de niri: una línea spawn activa con el shell.
            value: /^\s*spawn[^\n]*niri-shell/m.test(niriConfig.text()) ? "sí" : "no"
            available: false
            tooltip: "Se cambia en ~/.config/niri/config.kdl (spawn-sh-at-startup)"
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
