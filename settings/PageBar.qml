import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageBar: apariencia del vidrio y opciones de la barra.
//
// Desenfoque: el shell solo puede pedir "desenfocar aquí" (encendido/apagado);
// la intensidad la fija niri para todas las ventanas (bloque blur de su config).

ColumnLayout {
    spacing: 12

    Section {
        title: "Apariencia de las islas"
        ValueSlider {
            Layout.fillWidth: true
            label: "Opacidad"
            from: 30
            to: 100
            value: Config.glass.opacity
            display: value + " %" + (Theme.light && value < 70 ? " (70 en claro)" : "")
            onMoved: v => Config.glass.opacity = v
        }
        ValueSlider {
            Layout.fillWidth: true
            label: "Desenfoque"
            from: 0
            to: 40
            value: Config.glass.blur
            display: value === 0 ? "apagado" : value + " px"
            onMoved: v => Config.glass.blur = v
        }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: "0 apaga el desenfoque. La intensidad real la fija niri para todo el escritorio (bloque blur en su configuración); cambiarla requiere editar ~/.config/niri/config.kdl."
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
    }

    Section {
        title: "Barra e islas"
        OptionRow {
            name: "Posición"
            value: "arriba"
            available: false
            tooltip: "Por ahora la barra solo va arriba"
        }
        OptionRow {
            name: "Auto-ocultar"
            value: "no"
            available: false
            tooltip: "Todavía no implementado"
        }
        OptionRow {
            name: "Isla central"
            value: Config.bar.center === "media" ? "reproducción y hora" : "solo hora"
            onClicked: Config.bar.center = Config.bar.center === "media" ? "clock" : "media"
        }
        OptionRow {
            name: "Fecha"
            value: Config.bar.dateLang === "zh" ? "中文" : "español"
            onClicked: Config.bar.dateLang = Config.bar.dateLang === "zh" ? "es" : "zh"
        }
        OptionRow {
            name: "Temperatura en barra"
            value: Config.bar.showTemp ? "sí" : "no"
            onClicked: Config.bar.showTemp = !Config.bar.showTemp
        }
        OptionRow {
            name: "Bandeja de apps"
            value: Config.bar.showTray ? "sí" : "no"
            onClicked: Config.bar.showTray = !Config.bar.showTray
        }
    }
}
