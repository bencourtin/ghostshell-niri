import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.components

// PageAdvanced: recargar, exportar configuración, registros y animaciones.

ColumnLayout {
    id: root
    spacing: 12

    property string exported: ""

    Process {
        id: exporter
        onExited: code => root.exported = code === 0 ? "guardado" : "error"
    }

    Section {
        title: "Opciones"
        OptionRow {
            name: "Recargar shell"
            value: "ejecutar"
            onClicked: Quickshell.reload(false)
        }
        OptionRow {
            readonly property string dest: Quickshell.env("HOME") + "/niri-shell-config-" + Qt.formatDate(new Date(), "yyyyMMdd") + ".json"
            name: "Exportar configuración"
            value: root.exported || "JSON"
            tooltip: "Copia config.json a " + dest.replace(Quickshell.env("HOME"), "~")
            onClicked: {
                exporter.command = ["cp", "--", Config.path, dest];
                exporter.running = true;
            }
        }
        OptionRow {
            name: "Importar configuración"
            value: "elegir"
            available: false
            tooltip: "Sin selector de archivos todavía: copia tu JSON a ~/.config/niri-shell/config.json (se recarga solo)"
        }
        OptionRow {
            name: "Ver registros"
            value: "abrir"
            tooltip: "qs log en una terminal"
            onClicked: Quickshell.execDetached(["alacritty", "-e", "qs", "log", "-p", Quickshell.shellDir, "-f"])
        }
        OptionRow {
            name: "Mostrar FPS"
            value: "no"
            available: false
            tooltip: "Todavía no implementado"
        }
        OptionRow {
            name: "Animaciones"
            value: ({
                    full: "sí",
                    reduced: "reducidas",
                    none: "no"
                })[Config.advanced.animations]
            onClicked: {
                const steps = ["full", "reduced", "none"];
                Config.advanced.animations = steps[(steps.indexOf(Config.advanced.animations) + 1) % steps.length];
            }
        }
    }
}
