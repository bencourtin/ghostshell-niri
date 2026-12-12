import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageScreen: salida/entrada de audio, escala, luz nocturna, bloqueo y
// suspensión por inactividad.

ColumnLayout {
    spacing: 12

    Section {
        title: "Audio"
        OptionRow {
            name: "Salida de audio"
            value: Audio.label(Audio.sink)
            available: Audio.sinks.length > 1
            tooltip: Audio.sinks.length > 1 ? "Clic: siguiente salida (" + Audio.sinks.length + ")" : "Solo hay una salida"
            onClicked: Audio.nextSink()
        }
        OptionRow {
            name: "Entrada de audio"
            value: Audio.label(Audio.source)
            available: Audio.sources.length > 1
            tooltip: Audio.sources.length > 1 ? "Clic: siguiente entrada (" + Audio.sources.length + ")" : "Solo hay una entrada"
            onClicked: Audio.nextSource()
        }
    }

    Section {
        title: "Pantalla"
        Repeater {
            model: Display.outputs
            delegate: OptionRow {
                required property var modelData
                name: "Escala · " + modelData.name
                value: Math.round(modelData.scale * 100) + " %"
                tooltip: "Clic: 100 → 125 → 150 %. Dura hasta reiniciar niri (no se guarda en su config)"
                onClicked: Display.cycleScale(modelData.name)
            }
        }
        OptionRow {
            name: "Luz nocturna"
            value: Config.screen.nightAuto ? "al atardecer" : "manual"
            tooltip: "Al atardecer: wlsunset con la ubicación de " + Config.weather.city
            onClicked: Config.screen.nightAuto = !Config.screen.nightAuto
        }
    }

    Section {
        title: "Inactividad"
        OptionRow {
            name: "Bloquear tras"
            value: Config.screen.lockAfter === 0 ? "nunca" : Config.screen.lockAfter + " min"
            tooltip: "Respeta la Cafeína del centro de control"
            onClicked: {
                const steps = [0, 5, 10, 15];
                Config.screen.lockAfter = steps[(steps.indexOf(Config.screen.lockAfter) + 1) % steps.length];
            }
        }
        OptionRow {
            name: "Suspender tras"
            value: Config.screen.suspendAfter === 0 ? "nunca" : (Config.screen.suspendAfter >= 60 ? Config.screen.suspendAfter / 60 + " h" : Config.screen.suspendAfter + " min")
            tooltip: "Bloquea antes de suspender. Respeta la Cafeína"
            onClicked: {
                const steps = [0, 30, 60];
                Config.screen.suspendAfter = steps[(steps.indexOf(Config.screen.suspendAfter) + 1) % steps.length];
            }
        }
    }
}
