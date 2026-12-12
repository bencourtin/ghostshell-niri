// WindowsIsland: isla 1, un punto por ventana del escritorio visible.
//
// La ventana activa del escritorio se dibuja como una píldora alargada con el
// color de acento (30 px); el resto, puntos de 11 px del color del texto.
// Clic = enfocar esa ventana. Al pasar el mouse, el título en un tooltip.
//
// ScriptModel con objectProp "id" mantiene vivo el delegado de cada ventana
// aunque la lista se regenere: así el ancho anima en vez de saltar.

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

Island {
    id: root

    required property string output

    readonly property var ws: Niri.activeWorkspaceOn(output)
    readonly property var list: {
        // Depende de Niri.windows y Niri.workspaces (los lee windowsOn).
        Niri.windows;
        Niri.workspaces;
        return Niri.windowsOn(output);
    }

    leftPadding: 10
    spacing: 0

    Repeater {
        model: ScriptModel {
            values: root.list
            objectProp: "id"
        }

        delegate: Item {
            id: slot
            required property var modelData
            readonly property bool active: root.ws?.active_window_id === modelData.id
            readonly property bool hovered: area.containsMouse

            // El punto y la píldora comparten una zona clicable de 44 × 44.
            Layout.preferredWidth: Theme.size.hit
            Layout.preferredHeight: Theme.size.hit

            Rectangle {
                id: dot
                anchors.centerIn: parent
                height: Config.verticalBar && slot.active ? 30 : 11
                radius: 5.5
                width: !Config.verticalBar && slot.active ? 30 : 11
                color: slot.active ? Theme.accent : (slot.hovered ? Theme.alpha(Theme.accent, 0.7) : Theme.text)
                Behavior on width {
                    NumberAnimation {
                        duration: 300 * Theme.anim.scale
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.2, 1.25, 0.3, 1, 1, 1]
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 300 * Theme.anim.scale
                    }
                }
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.focusWindow(slot.modelData.id)
            }

            Timer {
                id: delay
                interval: 500
                running: area.containsMouse
            }
            Tooltip {
                target: slot
                text: slot.modelData.title || slot.modelData.app_id || ""
                shown: area.containsMouse && !delay.running
            }
        }
    }

    // Escritorio vacío: un aro tenue, para que la isla no desaparezca.
    Item {
        visible: root.list.length === 0
        Layout.preferredWidth: 22
        Layout.preferredHeight: Theme.size.hit
        Rectangle {
            anchors.centerIn: parent
            width: 11
            height: 11
            radius: 5.5
            color: "transparent"
            border.width: 1.5
            border.color: Theme.alpha(Theme.text, 0.4)
        }
    }
}
