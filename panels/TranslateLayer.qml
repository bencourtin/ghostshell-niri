// TranslateLayer: la tarjeta del traductor, bajo la isla.
// Ventana propia: no le quita el teclado a la app. Se cierra con el botón, con
// el mismo atajo, o con Esc tras hacer clic en ella.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData

    readonly property string focusedOutput: Niri.workspaces.find(w => w.is_focused)?.output ?? ""
    visible: Translator.visible && (focusedOutput === "" || focusedOutput === modelData.name)

    anchors.top: true
    margins.top: 8
    implicitWidth: 480
    // Alto fijo y máscara sobre la tarjeta: cambiar el alto de la superficie
    // llega tarde. No reserva espacio ni empuja ventanas.
    implicitHeight: 520
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    mask: Region { item: card }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niri-shell-translate"
    // Sin foco al aparecer. Al pasar el puntero se vuelve "a demanda": un
    // clic en la tarjeta le da el teclado y entonces Esc la cierra.
    property bool engaged: false
    onVisibleChanged: engaged = false
    WlrLayershell.keyboardFocus: engaged ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    Glass {
        id: card
        width: parent.width
        height: Math.min(parent.height, column.implicitHeight + 36)
        radius: 24
        HoverHandler { onHoveredChanged: if (hovered) win.engaged = true }
        focus: true
        Keys.onEscapePressed: Translator.close()

        ColumnLayout {
            id: column
            x: 18
            y: 18
            width: parent.width - 36
            spacing: 10

            RowLayout {
                spacing: 8
                Chip {
                    text: Translator.dir === "es-zh" ? "ES a ZH" : "ZH a ES"
                    icon: "swap"
                    onClicked: Translator.swap()
                }
                Text {
                    Layout.fillWidth: true
                    text: "Local · " + Translator.model
                    elide: Text.ElideRight
                    color: Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 10
                }
                RoundIconButton {
                    icon: "close"
                    tooltip: "Cerrar"
                    onClicked: Translator.close()
                }
            }
            Body {
                text: Translator.source
                font.family: Theme.font.cjk
                font.pixelSize: 20
                maximumLineCount: 5
            }
            Body {
                text: Translator.pinyin
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 12
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.alpha(Theme.overlay, 0.14)
            }
            Body {
                text: Translator.busy ? "Traduciendo…" : (Translator.error || Translator.out)
                color: Translator.error ? Theme.warm : Theme.accent
                font.family: Theme.font.cjk
                font.pixelSize: Translator.error ? 13 : 18
                maximumLineCount: 8
            }
            Body {
                text: Translator.note
                color: Theme.muted
                font.pixelSize: 11
            }
            RowLayout {
                visible: Translator.out !== ""
                spacing: 8
                Chip {
                    text: "Copiar"
                    icon: "clipboard"
                    onClicked: Translator.copy()
                }
                Chip {
                    visible: Hsk.enabled
                    text: "Guardar en HSK"
                    icon: "plus"
                    onClicked: Translator.save()
                }
                Text {
                    text: Translator.status
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
            }
        }
    }

    component Body: Text {
        Layout.fillWidth: true
        visible: text !== ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        color: Theme.text
        font.family: Theme.font.sans
    }
}
