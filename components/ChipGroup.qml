import QtQuick
import qs.services

// ChipGroup: chips de opción única (o múltiple) que se reparten en filas.
//
//   ChipGroup { options: [["light","Claro"],["dark","Oscuro"]]; current: "light"
//               onPicked: v => ... }
//   disabled: lista de valores que se muestran atenuados (no disponibles)

Flow {
    id: root

    property var options: []      // [[valor, etiqueta], ...]
    property var current          // valor elegido (o lista si multi)
    property bool multi: false
    property var disabled: []
    property string disabledTip: ""
    property var disabledTips: ({})   // valor -> texto propio (si no, disabledTip)
    property int chipRadius: 14
    property int chipPadding: 14    // a cada lado del texto
    signal picked(var value)

    spacing: 8

    Repeater {
        model: root.options
        delegate: Rectangle {
            id: chip
            required property var modelData
            readonly property bool on: root.multi ? (root.current ?? []).indexOf(modelData[0]) >= 0 : root.current === modelData[0]
            readonly property bool ok: root.disabled.indexOf(modelData[0]) < 0
            implicitHeight: Theme.size.hit
            implicitWidth: label.implicitWidth + 2 * root.chipPadding
            radius: root.chipRadius
            opacity: ok ? 1 : 0.45
            color: on ? Theme.accent : Theme.alpha(Theme.overlay, ma.containsMouse && ok ? 0.08 : 0)
            border.width: 1
            border.color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
            Behavior on color {
                ColorAnimation {
                    duration: Theme.anim.fast
                }
            }
            Text {
                id: label
                anchors.centerIn: parent
                text: chip.modelData[1]
                color: chip.on ? Theme.accentFg : Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: chip.ok ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (chip.ok)
                    root.picked(chip.modelData[0])
            }
            Timer {
                id: d
                interval: 500
                running: ma.containsMouse && !chip.ok
            }
            Tooltip {
                target: chip
                text: root.disabledTips[chip.modelData[0]] ?? root.disabledTip
                shown: ma.containsMouse && !chip.ok && !d.running
            }
        }
    }
}
