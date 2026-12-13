import QtQuick
import QtQuick.Effects

// Vidrio (.g del mockup): sombra, desenfoque del fondo, tinte y borde.
// `backdrop` es la imagen ya desenfocada que cubre la pantalla; aquí se recorta
// la parte que queda detrás de este rectángulo.
Item {
    id: root
    property real radius: 24
    property Item backdrop

    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        offset.y: 12
        blur: 34
        color: Qt.rgba(0, 0, 0, 0.35)
    }
    ShaderEffectSource {
        id: slice
        anchors.fill: parent
        visible: false
        sourceItem: root.backdrop
        // Nombrar las posiciones hace que el recorte se recalcule si se mueven.
        sourceRect: {
            void (root.x + root.y + root.width + root.height + (root.parent?.x ?? 0) + (root.parent?.y ?? 0));
            return root.backdrop ? root.mapToItem(root.backdrop, 0, 0, root.width, root.height) : Qt.rect(0, 0, 0, 0);
        }
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: slice
        maskEnabled: true
        maskSource: mask
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder
    }
}
