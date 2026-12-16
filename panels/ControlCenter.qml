// ControlCenter: el centro de control (clic derecho en el engranaje).
//
//   Cabecera   título + editar accesos (hito 5) · recargar shell · ajustes
//              (hito 5) · apagado (abre el menú de apagado)
//   Sliders    brillo (ddcutil), volumen y micrófono (PipeWire)
//   Accesos    grilla de 6 columnas, como el mockup:
//                Red (3)        Bluetooth (2)   Cafeína (1)
//                Micrófono (1)  Sonido (2)      Apariencia (3)
//                No molestar (1)                Luz nocturna (5)
//
// Lo que no se puede usar todavía queda atenuado y su tooltip dice por qué.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.components

ColumnLayout {
    id: root

    // Ancho del panel (340 en el mockup) menos el relleno de 14 por lado.
    readonly property real inner: 340 - 28
    // Ancho de una columna de la grilla de accesos (6 columnas, separación 8).
    readonly property real col: (inner - 5 * 8) / 6
    function span(n: int): real {
        return n * col + (n - 1) * 8;
    }

    spacing: 10

    readonly property var bt: Bluetooth.defaultAdapter

    // Al abrir, releer el brillo del monitor (puede haberse cambiado con sus botones).
    Component.onCompleted: Brightness.refresh()

    // ---------- cabecera ----------
    RowLayout {
        Layout.preferredWidth: root.inner
        spacing: 0
        Text {
            Layout.fillWidth: true
            text: "Centro de control"
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.title
            font.weight: Font.Bold
        }
        HeaderButton {
            icon: "edit"
            available: false
            tooltip: "Editar accesos · todavía no implementado"
        }
        HeaderButton {
            icon: "restart"
            tooltip: "Recargar shell"
            onClicked: Quickshell.reload(false)
        }
        HeaderButton {
            icon: "settings"
            tooltip: "Todos los ajustes"
            onClicked: Panels.open("settings", Panels.output)
        }
        HeaderButton {
            icon: "power"
            tooltip: "Opciones de apagado"
            onClicked: Panels.toggle("power", Panels.output)
        }
    }

    // ---------- sliders ----------
    LevelSlider {
        Layout.preferredWidth: root.inner
        label: "Brillo"
        available: Brightness.available
        note: Brightness.bus === "" ? "sin DDC/CI" : "leyendo…"
        value: Brightness.max > 0 ? Math.round(Brightness.value * 100 / Brightness.max) : 0
        onMoved: v => Brightness.set(Math.round(v * Brightness.max / 100))
    }
    LevelSlider {
        Layout.preferredWidth: root.inner
        label: "Volumen"
        available: Audio.ready
        muted: Audio.muted
        note: "sin salida"
        value: Audio.percent
        onMoved: v => Audio.setVolume(v / 100)
    }
    LevelSlider {
        Layout.preferredWidth: root.inner
        label: "Micrófono"
        available: Audio.micReady
        muted: Audio.micMuted
        note: "sin micrófono"
        value: Audio.micPercent
        onMoved: v => Audio.setMicVolume(v / 100)
    }

    // ---------- accesos rápidos ----------
    // Tres filas con anchos fijos por "span" (equivale a grid-column: span N).
    RowLayout {
        spacing: 8
        Tile {
            Layout.preferredWidth: root.span(3)
            icon: Network.kind === "wifi" ? "wifi" : (Network.kind === "wired" ? "ethernet" : "wifi-off")
            name: "Red"
            sub: Network.kind === "wired" ? "Cableada" : (Network.kind === "wifi" ? Network.name : "Desconectada")
            on: Network.kind !== "none"
            // Solo estado: apagar la red desde aquí te dejaría sin conexión.
            clickable: false
            tooltip: "Red: " + (Network.name || "sin conexión") + " · solo informa"
        }
        Tile {
            Layout.preferredWidth: root.span(2)
            icon: "bluetooth"
            name: "Bluetooth"
            sub: root.bt ? (root.bt.enabled ? "sí" : "no") : "sin adaptador"
            on: root.bt?.enabled ?? false
            available: root.bt !== null
            tooltip: root.bt ? "Bluetooth: " + sub : "Bluetooth: no hay adaptador (o el servicio bluetooth está apagado)"
            onClicked: root.bt.enabled = !root.bt.enabled
        }
        Tile {
            Layout.preferredWidth: root.span(1)
            wide: false
            icon: "bolt"
            name: "Cafeína"
            sub: Toggles.caffeine ? "activa" : "inactiva"
            on: Toggles.caffeine
            onClicked: Toggles.caffeine = !Toggles.caffeine
        }
    }
    RowLayout {
        spacing: 8
        Tile {
            Layout.preferredWidth: root.span(1)
            wide: false
            icon: Audio.micMuted ? "mic-off" : "mic"
            name: "Micrófono"
            sub: Audio.micMuted ? "silenciado" : "activo"
            on: !Audio.micMuted
            available: Audio.micReady
            onClicked: Audio.toggleMicMute()
        }
        Tile {
            Layout.preferredWidth: root.span(2)
            icon: Audio.muted ? "volume-mute" : "volume"
            name: "Sonido"
            sub: Audio.muted ? "mudo" : Audio.percent + "%"
            on: !Audio.muted
            available: Audio.ready
            onClicked: Audio.toggleMute()
        }
        Tile {
            Layout.preferredWidth: root.span(3)
            icon: Theme.light ? "sun" : "moon"
            name: "Apariencia"
            sub: Theme.light ? "Claro" : "Oscuro"
            on: Theme.light
            onClicked: Config.theme.mode = Theme.light ? "dark" : "light"
        }
    }
    RowLayout {
        spacing: 8
        Tile {
            Layout.preferredWidth: root.span(1)
            wide: false
            icon: Notifs.dnd ? "bell-off" : "bell"
            name: "No molestar"
            sub: GameMode.active ? "por el modo juego" : (Notifs.dnd ? "sí" : "no")
            on: Notifs.dnd
            // El modo juego lo fuerza: se controla desde el menú de juego.
            clickable: !GameMode.active
            tooltip: "No molestar: " + sub
            onClicked: Notifs.toggleDnd()
        }
        Tile {
            Layout.preferredWidth: root.span(5)
            icon: "moon"
            name: "Luz nocturna"
            sub: Toggles.auto ? "al atardecer" : (Toggles.nightLight ? "sí · " + Toggles.nightTemp + " K" : "no")
            on: Toggles.nightLight || Toggles.auto
            // En modo automático se controla desde Ajustes > Pantalla y audio.
            clickable: !Toggles.auto
            onClicked: Toggles.nightLight = !Toggles.nightLight
        }
    }

    MenuButton {
        visible: Focus.enabled
        filled: true
        text: Focus.active ? "Enfoque en curso · terminar" : "Empezar enfoque"
        onClicked: {
            if (Focus.active)
                Focus.end();
            else
                Focus.start();
            Panels.close();
        }
    }
}
