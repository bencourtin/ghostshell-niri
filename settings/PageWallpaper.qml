import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageWallpaper: todos los fondos de la carpeta y opciones.
// Aplicar un fondo usa el script del rice (awww + matugen) y después regenera
// el tema de este shell.

ColumnLayout {
    spacing: 12

    Section {
        title: "Fondos" + (Wallpapers.applying ? " · aplicando…" : "")
        WallpaperGrid {
            Layout.fillWidth: true
            thumbHeight: 150
        }
    }

    Section {
        title: "Opciones"
        OptionRow {
            name: "Selector rápido y Wallhaven"
            value: "abrir"
            tooltip: "También: > fondos en el lanzador"
            onClicked: Panels.open("walls", Panels.output)
        }
        OptionRow {
            name: "Carpeta"
            value: Config.wallpaper.dir.replace(Session.user ? "/home/" + Session.user : "", "~")
            available: false
            tooltip: "Se cambia en config.json (wallpaper.dir)"
        }
        OptionRow {
            name: "Cambio automático"
            value: ({
                    no: "no",
                    hour: "cada hora",
                    day: "cada día"
                })[Config.wallpaper.auto]
            onClicked: {
                const steps = ["no", "hour", "day"];
                Config.wallpaper.auto = steps[(steps.indexOf(Config.wallpaper.auto) + 1) % steps.length];
            }
        }
        OptionRow {
            name: "Transición"
            value: "círculo"
            available: false
            tooltip: "La fija el script de fondos del rice (awww --transition-type grow)"
        }
        OptionRow {
            name: "Un fondo por monitor"
            value: "no"
            available: false
            tooltip: "Hay un solo monitor conectado"
        }
    }
}
