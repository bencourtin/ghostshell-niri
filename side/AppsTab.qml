// AppsTab: pestaña Apps del panel lateral. Buscador + grilla de 4 columnas.
// Escribir filtra (el buscador tiene el foco al abrir); Enter abre la primera aplicación visible.
// Las aplicaciones se agrupan igual que en el lanzador.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 12

    property string category: "Todas"
    readonly property var groups: Apps.groups(input.text).filter(g => category === "Todas" || g.name === category)

    function launch(e) {
        Apps.launch(e);
        Panels.close();
    }

    // Buscador.
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Theme.size.hit
        radius: 22
        color: Theme.alpha(Theme.overlay, 0.06)
        border.width: 1
        border.color: input.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 10
            Icon {
                name: "search"
                size: 16
                color: Theme.muted
            }
            TextInput {
                id: input
                Layout.fillWidth: true
                focus: true
                color: Theme.text
                selectionColor: Theme.alpha(Theme.accent, 0.4)
                font.family: Theme.font.sans
                font.pixelSize: 14
                clip: true
                Component.onCompleted: forceActiveFocus()
                Keys.onReturnPressed: if (root.groups.length > 0)
                    root.launch(root.groups[0].apps[0])
                Keys.onEscapePressed: Panels.close()
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: "Buscar…"
                    color: Theme.muted
                    font: input.font
                }
            }
        }
    }

    ChipGroup {
        Layout.fillWidth: true
        options: ["Todas", ...Apps.categories].map(name => [name, name])
        current: root.category
        onPicked: value => root.category = value
    }
    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        model: root.groups
        spacing: 10
        boundsBehavior: Flickable.StopAtBounds
        delegate: Column {
            id: group
            required property var modelData
            width: ListView.view.width
            Text {
                text: group.modelData.name
                color: Theme.muted
                font.family: Theme.font.sans
                font.bold: true
            }
            Grid {
                width: parent.width
                columns: 4
                Repeater {
                    model: group.modelData.apps
                    delegate: Item {
                        id: cell
                        required property var modelData
                        width: group.width / 4
                        height: 88
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 16
                            color: Theme.alpha(Theme.overlay, ma.containsMouse ? 0.15 : 0.08)
                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.anim.fast
                                }
                            }
                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width - 8
                                spacing: 6
                                IconImage {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitSize: 30
                                    source: Quickshell.iconPath(cell.modelData.icon, "application-x-executable")
                                    asynchronous: true
                                }
                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: cell.modelData.name
                                    elide: Text.ElideRight
                                    color: Theme.text
                                    font.family: Theme.font.sans
                                    font.pixelSize: 12
                                }
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.launch(cell.modelData)
                            }
                        }
                    }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: root.groups.length === 0
            text: "Sin aplicaciones"
            color: Theme.muted
            font.family: Theme.font.sans
        }
    }
}
