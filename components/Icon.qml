// Icon: el único componente de íconos del shell.
//
// Carga un SVG blanco de icons/white/ (rejilla de 24, trazo 1.75; ver
// icons/icons.json) y lo tiñe con el color pedido, así sigue a Matugen.
// sourceSize = tamaño real: Qt rasteriza el SVG a esa medida (por la escala de
// la pantalla) y no se ve borroso.
//
//   Icon { name: "bell"; color: Theme.text; size: 18 }

import QtQuick
import QtQuick.Effects
import qs.services

Item {
    id: root

    property string name
    property color color: Theme.text
    property real size: 18

    implicitWidth: size
    implicitHeight: size

    Image {
        id: source
        anchors.fill: parent
        source: root.name ? Qt.resolvedUrl("../icons/white/" + root.name + ".svg") : ""
        sourceSize: Qt.size(root.size, root.size)
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: source
        colorization: 1
        colorizationColor: Qt.rgba(root.color.r, root.color.g, root.color.b, 1)
        opacity: root.color.a
    }
}
