import QtQuick

// Botón: clic, foco con Tab, Enter/Espacio y leve hundimiento al pulsar.
Rectangle {
    id: root
    signal clicked()
    property string label               // nombre accesible

    implicitHeight: 44
    implicitWidth: 44
    radius: height / 2
    color: "transparent"
    activeFocusOnTab: enabled
    scale: area.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 120 } }

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Rectangle {                          // anillo de foco
        anchors.fill: parent
        anchors.margins: -4
        radius: root.radius + 4
        color: "transparent"
        border.width: 3
        border.color: Theme.accent
        visible: root.activeFocus
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
