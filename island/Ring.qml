// Anillo de progreso (0..1).

import QtQuick
import QtQuick.Shapes
import qs.services

Shape {
    id: root
    property real value
    property real size: 28
    implicitWidth: size
    implicitHeight: size
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: Theme.alpha(Theme.accent, 0.2)
        strokeWidth: 4
        fillColor: "transparent"
        PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: root.size / 2 - 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 }
    }
    ShapePath {
        strokeColor: Theme.accent
        strokeWidth: 4
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: root.size / 2 - 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * root.value }
    }
}
