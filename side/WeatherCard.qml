// WeatherCard: tarjeta de las pestañas del clima (título y nota a la derecha).
// Los hijos se apilan en columna. También define cómo se ve el texto secundario.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Card {
    id: root
    property string title
    property string note
    default property alias content: col.data

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 24
    radius: 18
    border.width: 1
    border.color: Theme.alpha(Theme.accent, 0.18)

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 8
        RowLayout {
            visible: root.title !== ""
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: root.title
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.title
                font.weight: Font.Bold
            }
            WeatherText { text: root.note; mono: true }
        }
    }
}
