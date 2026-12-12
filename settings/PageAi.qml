import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageAi: ajustes del chat con IA. El chat llega en el hito 6: aquí se ven
// las opciones que tendrá, atenuadas.

ColumnLayout {
    spacing: 12

    Section {
        title: "Opciones"
        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: "El chat con IA llega en el hito 6 (claude, codex, agy y Ollama con tus propios planes)."
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 12
        }
        Repeater {
            model: [["Proveedor por defecto", "Claude"], ["Herramientas de las CLI", "desactivadas"], ["Guardar historial", "en este equipo"], ["Liberar GPU tras", "5 min"], ["Atajo de teclado", "Mod+A"]]
            delegate: OptionRow {
                required property var modelData
                name: modelData[0]
                value: modelData[1]
                available: false
                tooltip: "Llega con el chat (hito 6)"
            }
        }
    }
}
