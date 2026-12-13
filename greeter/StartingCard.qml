import QtQuick
import QtQuick.Shapes

// Estado "iniciando sesión".
Glass {
    id: root
    radius: 28
    height: column.implicitHeight + 72

    Column {
        id: column
        y: 36
        width: parent.width
        spacing: 16

        Shape {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 56
            height: 56
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.line
                strokeWidth: 4
                fillColor: "transparent"
                PathAngleArc { centerX: 28; centerY: 28; radiusX: 26; radiusY: 26; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: Theme.accent
                strokeWidth: 4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 28; centerY: 28; radiusX: 26; radiusY: 26; startAngle: -135; sweepAngle: 90 }
            }
            RotationAnimator on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite; running: root.visible }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Iniciando " + (Greeter.session?.name ?? "")
            font { family: Theme.sans; pixelSize: 18; bold: true }
            color: Theme.text
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 48
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
            text: Greeter.session?.argv.join(" ") ?? ""
            font { family: Theme.mono; pixelSize: 12 }
            color: Theme.muted
        }
        Btn {
            visible: Greeter.preview
            anchors.horizontalCenter: parent.horizontalCenter
            label: "Volver"
            width: 180
            border.width: 1
            border.color: Theme.line
            onClicked: Greeter.cancel()
            Text { anchors.centerIn: parent; text: "Volver (vista previa)"; font { family: Theme.sans; pixelSize: 13 } color: Theme.text }
        }
    }
}
