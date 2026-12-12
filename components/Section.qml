import QtQuick
import QtQuick.Layouts
import qs.services

// Section: tarjeta de Ajustes con título (radio 18, relleno 14, separación 8).
// Los hijos se apilan en columna debajo del título.

Rectangle {
    id: root

    property string title
    default property alias content: col.data

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 28
    radius: 18
    color: Theme.alpha(Theme.overlay, 0.07)

    ColumnLayout {
        id: col
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 14
        }
        spacing: 8
        Text {
            visible: root.title !== ""
            text: root.title
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.title
            font.weight: Font.Bold
        }
    }
}
