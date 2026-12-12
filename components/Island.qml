import QtQuick
import QtQuick.Layouts
import qs.services

// Isla lateral de vidrio. El contenido se dispone a lo largo del borde elegido.

Item {
    id: root

    default property alias content: row.data
    property real leftPadding: 10
    property real rightPadding: leftPadding
    property real spacing: 4
    // Expuesto para recortar el desenfoque con la misma forma.
    readonly property real radius: Theme.size.islandRadius

    property real extent: (Config.verticalBar ? row.implicitHeight : row.implicitWidth) + leftPadding + rightPadding
    implicitHeight: Config.verticalBar ? extent : Theme.size.bar
    implicitWidth: Config.verticalBar ? Theme.size.bar : extent

    property bool ready: false
    Component.onCompleted: Qt.callLater(() => ready = true)
    Behavior on extent {
        enabled: root.ready && Theme.anim.scale > 0
        NumberAnimation {
            duration: 550 * Theme.anim.scale
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }

    Glass {
        anchors.fill: parent
        radius: root.radius
    }

    GridLayout {
        id: row
        anchors.centerIn: parent
        flow: Config.verticalBar ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: Config.verticalBar ? -1 : 1
        columns: Config.verticalBar ? 1 : -1
        rowSpacing: root.spacing
        columnSpacing: root.spacing
    }
}
