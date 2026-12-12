// LevelSlider: barra de nivel del centro de control (brillo, volumen, micrófono).
//
// Como en el mockup: una franja de 40 px con el relleno del acento al 45 % y
// un borde de 3 px marcando el nivel; a la izquierda el porcentaje, a la
// derecha el nombre. Se arrastra, se hace clic en cualquier punto o se usa la
// rueda (±5). Emite moved(valor) mientras se mueve; quien lo usa decide qué
// hacer con él (ddcutil, PipeWire...).
//
// `available: false` lo atenúa y muestra `note` en lugar del porcentaje.

import QtQuick
import qs.services

Item {
    id: root

    property string label
    property int value: 0          // 0..100
    property bool available: true
    property bool muted: false     // relleno gris (silenciado)
    property string note: ""

    signal moved(int value)

    implicitHeight: 40
    opacity: available ? 1 : 0.45

    // Mientras se arrastra se muestra el valor local, sin esperar al servicio.
    property int _drag: -1
    readonly property int shown: _drag >= 0 ? _drag : value

    Rectangle {
        id: track
        anchors.fill: parent
        radius: 12
        color: Theme.alpha(Theme.overlay, 0.10)
        clip: true

        Rectangle {
            width: parent.width * root.shown / 100
            height: parent.height
            color: Theme.alpha(root.muted ? Theme.muted : Theme.accent, 0.45)
            Behavior on width {
                enabled: root._drag < 0
                NumberAnimation {
                    duration: Theme.anim.fast
                    easing.type: Easing.OutCubic
                }
            }
            Rectangle {
                anchors.right: parent.right
                width: 3
                height: parent.height
                color: root.muted ? Theme.muted : Theme.accent
                visible: root.shown > 0
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        text: root.available ? root.shown + "%" : root.note
        color: Theme.text
        font.family: Theme.font.mono
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 12
        text: root.label
        color: Theme.text
        font.family: Theme.font.sans
        font.pixelSize: 12
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.available
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true

        function at(x: real): int {
            return Math.round(Math.max(0, Math.min(1, x / width)) * 100);
        }
        onPressed: mouse => {
            root._drag = at(mouse.x);
            root.moved(root._drag);
        }
        onPositionChanged: mouse => {
            if (pressed) {
                const v = at(mouse.x);
                if (v !== root._drag) {
                    root._drag = v;
                    root.moved(v);
                }
            }
        }
        onReleased: root._drag = -1
        onWheel: wheel => root.moved(Math.max(0, Math.min(100, root.value + (wheel.angleDelta.y > 0 ? 5 : -5))))
    }
}
