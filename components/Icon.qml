// Icon: íconos de línea dibujados con QtQuick.Shapes.
//
// Son los mismos trazos SVG del mockup (viewBox de 18×18, stroke 1.6), así que
// se ven idénticos y toman cualquier color del tema. Para agregar uno, se pega
// su atributo `d` en `paths` (los círculos se pasan a arcos con circle()).
//
//   Icon { name: "bell"; color: Theme.text; size: 18 }

import QtQuick
import QtQuick.Shapes
import qs.services

Item {
    id: root

    property string name
    property color color: Theme.text
    property real size: 18
    property real strokeWidth: 1.6

    implicitWidth: size
    implicitHeight: size

    // Círculo como dos arcos (PathSvg no entiende <circle>).
    function circle(cx: real, cy: real, r: real): string {
        return `M${cx - r} ${cy}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0`;
    }
    // Rectángulo con esquinas redondeadas (<rect rx>).
    function rect(x: real, y: real, w: real, h: real, r: real): string {
        return `M${x + r} ${y}h${w - 2 * r}a${r} ${r} 0 0 1 ${r} ${r}v${h - 2 * r}a${r} ${r} 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a${r} ${r} 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}a${r} ${r} 0 0 1 ${r} ${-r}z`;
    }

    readonly property var paths: ({
            // --- del mockup ---
            bell: "M4 13V8a5 5 0 0 1 10 0v5M2.5 13h13M7.5 15.5h3",
            apps: rect(3, 3, 5, 5, 1.5) + rect(10, 3, 5, 5, 1.5) + rect(3, 10, 5, 5, 1.5) + rect(10, 10, 5, 5, 1.5),
            cloudRain: "M5 11h8a3 3 0 0 0 .3-6 4.5 4.5 0 0 0-8.7 1A2.6 2.6 0 0 0 5 11zM6 13.5l-1 2.5M10 13.5l-1 2.5M14 13.5l-1 2.5",
            gear: circle(9, 9, 2.6) + circle(9, 9, 5.6) + "M9 1v2.4M9 14.6V17M1 9h2.4M14.6 9H17M3.3 3.3L5 5M13 13l1.7 1.7M14.7 3.3L13 5M5 13l-1.7 1.7",
            power: "M9 2v6M5 4.5a6.5 6.5 0 1 0 8 0",
            pencil: "M3 15l1-4 8-8 3 3-8 8z",
            reload: "M14.5 9a5.5 5.5 0 1 1-2-4.2M13 1.5v4H9",
            settings: circle(9, 9, 2.6) + circle(9, 9, 5.6) + "M9 1v2.4M9 14.6V17M1 9h2.4M14.6 9H17",
            // --- propios, con el mismo estilo ---
            volume: "M3 7h3l4-3v10l-4-3H3zM12.5 6.5a3.5 3.5 0 0 1 0 5M14.5 4.5a6.5 6.5 0 0 1 0 9",
            volumeLow: "M3 7h3l4-3v10l-4-3H3zM12.5 6.5a3.5 3.5 0 0 1 0 5",
            volumeMute: "M3 7h3l4-3v10l-4-3H3zM12.5 7l4 4M16.5 7l-4 4",
            wifi: "M2.5 7a9.5 9.5 0 0 1 13 0M5 9.8a6 6 0 0 1 8 0M7.4 12.5a2.6 2.6 0 0 1 3.2 0M9 15.2v.1",
            wifiOff: "M2.5 7a9.5 9.5 0 0 1 13 0M5 9.8a6 6 0 0 1 8 0M7.4 12.5a2.6 2.6 0 0 1 3.2 0M3 3l12 12",
            wired: "M6.5 2v3.5M11.5 2v3.5M4.5 5.5h9v3a4.5 4.5 0 0 1-9 0zM9 13v3"
        })

    Shape {
        width: 18
        height: 18
        // El trazo se diseña a 18 px y se escala al tamaño pedido.
        scale: root.size / 18
        transformOrigin: Item.TopLeft
        // CurveRenderer: bordes suaves sin multisampling.
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: root.paths[root.name] ?? ""
            }
        }
    }
}
