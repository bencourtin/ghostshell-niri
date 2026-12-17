// ToastLayer: ventana de las tarjetas de aviso, arriba a la derecha.
//
// Una sola para todo el shell (no una por monitor): así cada tarjeta, con su
// temporizador, existe una vez. Sale en el monitor con foco cuando aparece la
// primera y se queda ahí hasta que no quede ninguna. Nunca toma el teclado y
// la máscara deja pasar los clics fuera de las tarjetas.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

PanelWindow {
    id: win

    property var target: Quickshell.screens[0]
    screen: target
    Connections {
        target: Toasts
        function onCountChanged() {
            if (Toasts.count !== 1 || win.visible)
                return;
            const name = Niri.workspaces.find(w => w.is_focused)?.output;
            win.target = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
        }
    }

    visible: Toasts.count > 0
    anchors {
        top: true
        bottom: true
        right: true
    }
    implicitWidth: 360 + 2 * pad
    readonly property int pad: 40     // sitio para el brillo y la entrada
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niri-shell-toast"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        x: column.x
        y: column.y
        width: column.width
        height: column.height
    }
    BackgroundEffect.blurRegion: Theme.blurOn ? glass : null
    // Un hueco de desenfoque por tarjeta (6 = máximo de Ajustes). niri no
    // admite una lista generada, así que van escritos.
    component CardRegion: Region {
        required property int index
        readonly property Item card: column.cards[index] ?? null
        x: card ? column.x + card.x : 0
        y: card ? column.y + card.y : 0
        width: card ? card.width : 0
        height: card ? card.height : 0
        radius: 24
    }
    Region {
        id: glass
        CardRegion { index: 0 }
        CardRegion { index: 1 }
        CardRegion { index: 2 }
        CardRegion { index: 3 }
        CardRegion { index: 4 }
        CardRegion { index: 5 }
    }

    Column {
        id: column
        x: win.pad
        y: 12
        width: 360
        spacing: 12
        property var cards: []
        function collect() {
            cards = Array.from({length: repeater.count}, (_, i) => repeater.itemAt(i)).filter(c => c);
        }
        Repeater {
            id: repeater
            model: Toasts.model
            delegate: Toast {
                width: column.width
                height: implicitHeight
            }
            onItemAdded: column.collect()
            onItemRemoved: Qt.callLater(column.collect)
        }
    }
}
