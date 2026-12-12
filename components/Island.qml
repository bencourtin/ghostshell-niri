import QtQuick
import QtQuick.Layouts
import qs.services

// Island: una isla de la barra (píldora de vidrio de 44 px de alto).
//
// Los hijos van en una fila centrada verticalmente; el ancho sigue al
// contenido con una animación con rebote (la curva del mockup,
// cubic-bezier(.2,1.25,.3,1): el 1.25 hace que se pase un poco y vuelva).
//
//   Island { leftPadding: 10; BarButton {...}; BarButton {...} }

Item {
    id: root

    default property alias content: row.data
    property real leftPadding: 10
    property real rightPadding: leftPadding
    property alias spacing: row.spacing
    // Expuesto para recortar el desenfoque con la misma forma.
    readonly property real radius: Theme.size.islandRadius

    implicitHeight: Theme.size.bar
    implicitWidth: row.implicitWidth + leftPadding + rightPadding

    // Sin animación en el primer cuadro: si no, todas las islas "crecen" al arrancar.
    property bool _ready: false
    Component.onCompleted: Qt.callLater(() => _ready = true)
    Behavior on implicitWidth {
        enabled: root._ready
        NumberAnimation {
            duration: 300 * Theme.anim.scale
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.2, 1.25, 0.3, 1, 1, 1]
        }
    }

    Glass {
        anchors.fill: parent
        radius: root.radius
    }

    RowLayout {
        id: row
        x: root.leftPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
    }
}
