import QtQuick
import QtQuick.Layouts
import qs.services

// PortView: aviso de puerto nuevo expuesto a la LAN (IslandState "port").
// "Cerrar proceso" pide dos clics, igual que en Ajustes.

Item {
    id: root

    readonly property var port: IslandState.payload
    readonly property bool closable: NetInfo.closable(port)
    readonly property bool ask: !!port && NetInfo.asking === port.key

    HoverHandler {
        onHoveredChanged: IslandState.hold(hovered)
    }

    component Action: Rectangle {
        id: action
        property string label
        property bool available: true
        property color fill: "transparent"
        property color ink: Theme.text
        signal clicked
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Theme.size.hit
        radius: 14
        opacity: available ? 1 : 0.45
        color: fill.a > 0 ? fill : Theme.alpha(Theme.overlay, area.containsMouse && available ? 0.16 : 0.10)
        Text {
            anchors.centerIn: parent
            text: action.label
            color: action.ink
            font.family: Theme.font.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: action.available ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (action.available)
                action.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 14
        anchors.bottomMargin: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "Nuevo puerto en escucha"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.weight: Font.Bold
            }
            Text {
                text: "expuesto a la LAN"
                color: Theme.warm
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }
        Text {
            Layout.fillWidth: true
            text: root.port ? root.port.name + " · " + root.port.host + " " + root.port.proto : ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 13
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Action {
                label: "Ver puertos"
                fill: Theme.accent
                ink: Theme.accentFg
                onClicked: {
                    NetInfo.tab = 0;
                    NetInfo.filter = 0;
                    Panels.settingsSection = "net";
                    IslandState.dismiss();
                    Panels.open("settings", "");
                }
            }
            Action {
                available: root.closable
                label: !root.closable ? (root.port?.kind === "protected" ? "del sistema" : "Requiere admin")
                    : root.ask ? "¿Seguro?" : root.port.kind === "own" ? "Cerrar proceso" : "Detener"
                fill: root.ask ? Theme.warm : "transparent"
                ink: root.ask ? Theme.warmFg : Theme.text
                onClicked: {
                    const second = root.ask;
                    NetInfo.requestClose(root.port);
                    if (second)
                        IslandState.dismiss();
                }
            }
        }
    }
}
