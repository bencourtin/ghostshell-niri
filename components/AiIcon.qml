// AiIcon: el ícono del botón de IA, en las cuatro variantes del mockup.
//   "bubble" (por defecto) | "orbit" | "han" (智) | "core"
// Trazos SVG del mockup sobre un lienzo de 20×20.

import QtQuick
import QtQuick.Shapes
import qs.services

Item {
    id: root

    property string variant: "bubble"
    property color color: Theme.warm
    readonly property var variants: [["orbit", "Órbita"], ["bubble", "Burbuja"], ["han", "智 (inteligencia)"], ["core", "Núcleo"]]
    readonly property string shown: variants.some(v => v[0] === variant) ? variant : "bubble"

    implicitWidth: 20
    implicitHeight: 20

    function circle(cx: real, cy: real, r: real): string {
        return `M${cx - r} ${cy}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0z`;
    }

    // Partes rellenas y partes de contorno de cada variante.
    readonly property string filled: shown === "orbit"
        ? "M10 5.5Q10.7 9.3 14.5 10Q10.7 10.7 10 14.5Q9.3 10.7 5.5 10Q9.3 9.3 10 5.5Z" + circle(10, 2, 1.9) + circle(18, 10, 1.9) + circle(10, 18, 1.9) + circle(2, 10, 1.9)
        : shown === "bubble" ? "M14.5 1.5Q15 4.5 18 5Q15 5.5 14.5 8.5Q14 5.5 11 5Q14 4.5 14.5 1.5Z"
        : shown === "core" ? circle(10, 10, 2.8) : ""
    readonly property string outline: shown === "bubble"
        ? "M10 3H5.5A2.5 2.5 0 0 0 3 5.5v6A2.5 2.5 0 0 0 5.5 14H6v3.5L10 14h4.5a2.5 2.5 0 0 0 2.5-2.5V10"
        : shown === "core" ? "M10 2l7 4v8l-7 4-7-4V6z" : ""

    Shape {
        visible: root.shown !== "han"
        width: 20
        height: 20
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: root.color
            PathSvg { path: root.filled }
        }
        ShapePath {
            strokeWidth: root.shown === "core" ? 1.4 : 1.6
            strokeColor: root.outline === "" ? "transparent" : root.color
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.outline }
        }
        // El anillo tenue de la órbita.
        ShapePath {
            strokeWidth: 1
            strokeColor: root.shown === "orbit" ? Theme.alpha(root.color, 0.45) : "transparent"
            fillColor: "transparent"
            PathSvg { path: root.shown === "orbit" ? root.circle(10, 10, 8) : "" }
        }
    }
    Text {
        visible: root.shown === "han"
        anchors.centerIn: parent
        text: "智"
        color: root.color
        font.family: Theme.font.cjk
        font.pixelSize: 17
        font.weight: Font.Bold
    }
}
