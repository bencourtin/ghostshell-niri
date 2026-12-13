import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageAi: ajustes del chat con IA.
//   Proveedor por defecto · modelo · herramientas de las CLI · historial
// Liberar GPU y el atajo quedan atenuados: lo primero es para Ollama (no
// instalado) y lo segundo vive en la config de niri.

ColumnLayout {
    spacing: 12

    Section {
        title: "Opciones"
        OptionRow {
            name: "Proveedor por defecto"
            value: Chat.current.name
            tooltip: "Clic: alterna entre los proveedores instalados"
            onClicked: {
                const ok = Chat.enabledIds.filter(id => Chat.available(id));
                if (ok.length > 1)
                    Config.ai.provider = ok[(ok.indexOf(Config.ai.provider) + 1) % ok.length];
            }
        }
        OptionRow {
            name: "Modelo"
            value: Chat.modelLabel()
            available: Chat.current.models.length > 1
            onClicked: {
                const ms = Chat.current.models.map(m => m[0]);
                Chat.setModel(ms[(ms.indexOf(Chat.currentModel) + 1) % ms.length]);
            }
        }
        OptionRow {
            name: "Esfuerzo"
            value: Chat.effortLabel()
            tooltip: "Clic: siguiente nivel (" + Chat.efforts.join(", ") + ")"
            onClicked: {
                const es = [""].concat(Chat.efforts);
                Chat.setEffort(es[(es.indexOf(Chat.currentEffort) + 1) % es.length]);
            }
        }
        OptionRow {
            name: "Herramientas de las CLI"
            value: Config.ai.tools === "off" ? "desactivadas" : "solo lectura"
            tooltip: "Claude: sin herramientas o solo Read/Glob/Grep. Codex siempre corre con sandbox de solo lectura"
            onClicked: Config.ai.tools = Config.ai.tools === "off" ? "readonly" : "off"
        }
        OptionRow {
            name: "Guardar historial"
            value: Config.ai.history ? "en este equipo" : "no"
            tooltip: "~/.local/state/niri-shell/chat/history.json"
            onClicked: {
                Config.ai.history = !Config.ai.history;
                Chat.saveHistory();
            }
        }
        OptionRow {
            name: "Liberar GPU tras"
            value: "—"
            available: false
            tooltip: "Solo aplica a modelos locales (Ollama), que no está instalado"
        }
        OptionRow {
            name: "Atajo de teclado"
            value: "Mod+A"
            available: false
            tooltip: "Requiere agregar un bind en ~/.config/niri/config.kdl (con tu aprobación). Mientras: qs ipc -p ~/proyectos/niri-shell call chat open"
        }
    }

    Section {
        title: "Icono del chat"
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ChipGroup {
                Layout.fillWidth: true
                options: preview.variants
                current: preview.shown
                onPicked: value => Config.ai.icon = value
            }
            AiIcon {
                id: preview
                variant: Config.ai.icon
            }
        }
    }

    Section {
        title: "Proveedores"
        Repeater {
            model: Chat.providers
            delegate: OptionRow {
                required property var modelData
                name: modelData.name + " · " + modelData.via
                value: Chat.installed[modelData.bin] ? (Chat.enabledIds.indexOf(modelData.id) >= 0 ? "listo" : "instalado, sin activar") : "no instalado"
                available: Chat.available(modelData.id)
            }
        }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: "Cada CLI usa tu propia sesión (plan), sin claves de API: ANTHROPIC_API_KEY y OPENAI_API_KEY se quitan del entorno para que no se cobre a la API."
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
    }
}
