import QtQuick
import QtQuick.Layouts
import qs.services

// ValueSlider: slider de ajuste en una fila: nombre · pista · valor.
// Emite moved(v) al soltar o con la rueda (no en cada píxel: así un cambio
// que dispara matugen no se lanza decenas de veces).

RowLayout {
    id: root

    property string label
    property int from: 0
    property int to: 100
    property int value: 0
    property string display: String(value)
    property bool available: true
    signal moved(int value)

    spacing: 12
    implicitHeight: Theme.size.hit
    opacity: available ? 1 : 0.45

    property int _drag: -1
    readonly property int shown: _drag >= 0 ? _drag : value

    Text {
        Layout.preferredWidth: 130
        text: root.label
        color: Theme.text
        font.family: Theme.font.sans
        font.pixelSize: Theme.font.body
    }

    Item {
        id: track
        Layout.fillWidth: true
        implicitHeight: Theme.size.hit
        readonly property real frac: (root.shown - root.from) / (root.to - root.from)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: Theme.alpha(Theme.overlay, 0.14)
            Rectangle {
                width: parent.width * track.frac
                height: 6
                radius: 3
                color: Theme.accent
            }
        }
        Rectangle {
            x: track.frac * (track.width - width)
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 9
            color: Theme.accent
            border.width: 3
            border.color: Theme.surface
        }
        MouseArea {
            anchors.fill: parent
            enabled: root.available
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function at(x: real): int {
                return Math.round(root.from + Math.max(0, Math.min(1, x / width)) * (root.to - root.from));
            }
            onPressed: mouse => root._drag = at(mouse.x)
            onPositionChanged: mouse => {
                if (pressed)
                    root._drag = at(mouse.x);
            }
            onReleased: {
                const v = root._drag;
                root._drag = -1;
                if (v !== root.value)
                    root.moved(v);
            }
            onWheel: wheel => root.moved(Math.max(root.from, Math.min(root.to, root.value + (wheel.angleDelta.y > 0 ? 1 : -1))))
        }
    }

    Text {
        Layout.preferredWidth: 56
        horizontalAlignment: Text.AlignRight
        text: root._drag >= 0 ? String(root._drag) : root.display
        color: Theme.text
        font.family: Theme.font.mono
        font.pixelSize: 12
    }
}
