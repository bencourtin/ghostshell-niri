// Avatar: foto del usuario (~/.face) o, si no hay, su inicial sobre un
// degradado del acento (como el mockup).

import QtQuick
import Quickshell.Widgets
import qs.services

ClippingRectangle {
    id: root
    property real size: 58
    property real borderWidth: 0
    property color borderColor: "transparent"

    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    color: "transparent"
    border.width: root.borderWidth
    border.color: root.borderColor

    Rectangle {
        anchors.fill: parent
        visible: Session.avatar === ""
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.accent }
            GradientStop { position: 1; color: Theme.mix(Theme.accent, Theme.warm, 0.4) }
        }
        Text {
            anchors.centerIn: parent
            text: Session.user.charAt(0).toUpperCase()
            color: Theme.accentFg
            font.family: Theme.font.sans
            font.pixelSize: root.size * 0.42
            font.weight: Font.Bold
        }
    }
    Image {
        anchors.fill: parent
        visible: Session.avatar !== ""
        source: Session.avatar
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.size * 2, root.size * 2)
    }
}
