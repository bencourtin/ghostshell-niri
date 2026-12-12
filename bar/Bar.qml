import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components
import qs.island

// Bar: la barra superior de un monitor (una instancia por pantalla).
//
// Es una sola ventana layer-shell transparente, de todo el ancho, con las cinco
// islas encima:
//
//   [ventanas][apps]        [   isla central   ]        [bandeja][sistema]
//
// Tres detalles de Wayland:
//   * exclusiveZone: niri deja libres 16 + 44 px arriba para que las ventanas
//     no tapen la barra. La ventana mide más (la isla central crece hasta
//     400 px con el dashboard, más la sombra), pero esa parte extra no
//     reserva espacio.
//   * mask: solo las islas reciben clics; el resto de la franja (huecos,
//     sombra) deja pasar el mouse a lo que haya debajo.
//   * BackgroundEffect.blurRegion: pide a niri (protocolo ext-background-effect,
//     niri 26.04+) que desenfoque el fondo SOLO detrás de cada isla, con sus
//     esquinas redondeadas. No hace falta ninguna regla en la config de niri.
//     La intensidad del desenfoque es global de niri (bloque `blur {}`).

PanelWindow {
    id: bar

    required property ShellScreen modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    // Margen + la isla en su tamaño más grande (dashboard, 400) + espacio para
    // la sombra. La franja sobrante es transparente y la máscara deja pasar los
    // clics: así la isla puede crecer sin redimensionar la ventana en cada cuadro.
    implicitHeight: Theme.size.margin + IslandState.sizes.dash[1] + Theme.shadowOffset + Theme.shadowBlur
    exclusiveZone: Theme.size.margin + Theme.size.bar
    color: "transparent"

    // Nombre de la superficie para niri (`niri msg layers`, layer-rules).
    WlrLayershell.namespace: "niri-shell-bar"
    WlrLayershell.layer: WlrLayer.Top

    // ---------- zonas que reciben clics ----------
    mask: Region {
        Region { item: windows }
        Region { item: apps }
        Region { item: center }
        Region { item: tray }
        Region { item: system }
    }

    // ---------- desenfoque detrás de cada isla ----------
    // Config.glass.blur = 0 lo apaga (sin regiones, niri no desenfoca nada).
    readonly property bool blurOn: Config.glass.blur > 0
    BackgroundEffect.blurRegion: Region {
        Region { item: bar.blurOn ? windows : null; radius: Theme.size.islandRadius }
        Region { item: bar.blurOn ? apps : null; radius: Theme.size.islandRadius }
        Region { item: bar.blurOn ? center : null; radius: Theme.size.islandRadius }
        Region { item: bar.blurOn ? tray : null; radius: Theme.size.islandRadius }
        Region { item: bar.blurOn ? system : null; radius: Theme.size.islandRadius }
    }

    // ---------- cafeína ----------
    // El inhibidor necesita una ventana visible: la barra siempre lo está.
    IdleInhibitor {
        window: bar
        enabled: Toggles.caffeine
    }

    // ---------- izquierda ----------
    RowLayout {
        x: Theme.size.margin
        y: Theme.size.margin
        spacing: Theme.size.gap

        WindowsIsland {
            id: windows
            output: bar.modelData.name
        }
        AppsIsland {
            id: apps
            output: bar.modelData.name
        }
    }

    // ---------- centro ----------
    CenterIsland {
        id: center
        x: Math.round((bar.width - width) / 2)
        y: Theme.size.margin
        width: implicitWidth
        height: implicitHeight
    }

    // ---------- derecha ----------
    RowLayout {
        anchors.right: parent.right
        anchors.rightMargin: Theme.size.margin
        y: Theme.size.margin
        spacing: Theme.size.gap

        TrayIsland {
            id: tray
            barWindow: bar
        }
        SystemIsland {
            id: system
            output: bar.modelData.name
        }
    }
}
