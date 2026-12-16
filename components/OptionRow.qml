import QtQuick
import QtQuick.Layouts
import qs.services

// OptionRow: fila de ajuste (44 px mínimo): nombre a la izquierda y valor en
// mono con el acento a la derecha. Clic = acción (normalmente, pasar al
// siguiente valor). `available: false` la atenúa y el tooltip explica por qué.

Rectangle {
    id: root

    property string name
    property string value
    property string valueIcon
    property bool available: true
    property string tooltip
    signal clicked

    Layout.fillWidth: true
    implicitHeight: Math.max(Theme.size.hit, col.implicitHeight + 16)
    radius: 12
    color: Theme.alpha(Theme.overlay, ma.containsMouse && available ? 0.11 : 0.06)
    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.fast
        }
    }

    RowLayout {
        id: col
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 10
        opacity: root.available ? 1 : 0.45
        Text {
            Layout.fillWidth: true
            text: root.name
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.body
        }
        Text {
            text: root.value
            color: Theme.accent
            font.family: Theme.font.mono
            font.pixelSize: 12
        }
        Icon {
            visible: root.valueIcon !== ""
            name: root.valueIcon
            size: 16
            color: Theme.accent
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.available)
            root.clicked()
    }
    Timer {
        id: d
        interval: 500
        running: ma.containsMouse
    }
    Tooltip {
        target: root
        text: root.tooltip
        shown: ma.containsMouse && !d.running
    }
}
