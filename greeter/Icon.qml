import QtQuick
import QtQuick.Shapes

// Los trazos SVG del mockup (viewBox 24×24).
Item {
    id: root
    property string name
    property color color: Theme.text
    implicitWidth: 18
    implicitHeight: 18

    readonly property var paths: ({
            suspend: "M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z",
            reboot: "M20 11a8 8 0 1 0-2.3 6.3M20 5v6h-6",
            poweroff: "M12 3v8M7 6a8 8 0 1 0 10 0",
            eye: "M2 12s3.5-6 10-6 10 6 10 6-3.5 6-10 6S2 12 2 12zM9.5 12a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0",
            enter: "M5 12h14M13 6l6 6-6 6",
            down: "M6 9l6 6 6-6"
        })

    Shape {
        width: 24
        height: 24
        scale: root.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color
            strokeWidth: 1.8
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.paths[root.name] ?? "" }
        }
    }
}
