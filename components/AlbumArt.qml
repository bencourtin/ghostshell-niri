import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.services

// AlbumArt: carátula de un reproductor MPRIS, recortada con esquinas.
// Sin carátula (o mientras carga) muestra un degradado del tema.
//   AlbumArt { player: Media.active; radius: 8 }
//   circle: true -> recorte redondo y degradado cónico (dashboard)

ClippingRectangle {
    id: root

    property MprisPlayer player: null
    property bool circle: false

    radius: circle ? width / 2 : 8
    color: "transparent"

    // Degradado de respaldo (cónico en círculos, como el mockup).
    Rectangle {
        anchors.fill: parent
        visible: !root.circle
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.warm }
            GradientStop { position: 1; color: Theme.accent }
        }
    }
    Shape {
        anchors.fill: parent
        visible: root.circle
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillGradient: ConicalGradient {
                centerX: root.width / 2
                centerY: root.height / 2
                GradientStop { position: 0; color: Theme.warm }
                GradientStop { position: 0.33; color: Theme.mix(Theme.warm, "black", 0.6) }
                GradientStop { position: 0.66; color: Theme.mix(Theme.accent, "black", 0.5) }
                GradientStop { position: 1; color: Theme.warm }
            }
            PathRectangle {
                width: root.width
                height: root.height
            }
        }
    }

    Image {
        anchors.fill: parent
        source: root.player?.trackArtUrl ?? ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(root.width * 2, root.height * 2)
    }
}
