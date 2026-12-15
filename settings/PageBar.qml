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
        OptionRow {
            name: "Clima animado"
            value: Config.weather.animated ? "sí" : "no"
            tooltip: "Fondo del panel de clima y círculos de la isla y la barra"
            onClicked: Config.weather.animated = !Config.weather.animated
        }
        Text {
            visible: Config.weather.animated
            text: "Intensidad de efectos"
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.body
        }
        ChipGroup {
            visible: Config.weather.animated
            Layout.fillWidth: true
            options: [["full", "Completa"], ["reduced", "Reducida"], ["static", "Fija"]]
            current: Config.weather.effects
            onPicked: value => Config.weather.effects = value
        }
    }

    Section {
        title: "Barra e islas"
        ChipGroup {
            Layout.fillWidth: true
            options: [["top", "Arriba"], ["left", "Izquierda"], ["bottom", "Abajo"], ["right", "Derecha"]]
            current: Config.barEdge
            onPicked: value => Config.bar.edge = value
        }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: "Arrastra para reordenar o cambiar de lado, o usa las flechas."
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 12
        }
        BarEditor {
            id: editor
            Layout.fillWidth: true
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
            name: "Bandeja de apps"
            value: Config.bar.showTray ? "sí" : "no"
            onClicked: Config.bar.showTray = !Config.bar.showTray
        }
    }
}
