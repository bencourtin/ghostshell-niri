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
    spacing: 8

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
        spacing: 4
        chipRadius: 22
        chipPadding: 13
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
            readonly property color tint: Apps.categoryColor(modelData.name)
            spacing: 6

            // Encabezado: punto de color, nombre, línea y cantidad.
            RowLayout {
                x: 4
                width: group.width - 8
                height: 22
                spacing: 8
                Rectangle {
                    implicitWidth: 8
                    implicitHeight: 8
                    radius: 4
                    color: group.tint
                }
                Text {
                    text: group.modelData.name
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.alpha(Theme.overlay, 0.12)
                }
                Text {
                    text: group.modelData.apps.length
                    color: Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 11
                }
            }
            Grid {
                id: grid
                width: parent.width
                columns: 4
                spacing: 8
                Repeater {
                    model: group.modelData.apps
                    delegate: Rectangle {
                        id: cell
                        required property var modelData
                        width: (grid.width - 3 * grid.spacing) / 4
                        height: 80
                        radius: 16
                        color: Theme.alpha(Theme.overlay, ma.containsMouse ? 0.15 : 0.07)
                        scale: ma.pressed ? 0.94 : 1
                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.anim.fast
                            }
                        }
                        ColumnLayout {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            spacing: 6
                            // El ícono sobre una ficha del color de la categoría.
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 36
                                implicitHeight: 36
                                radius: 12
                                color: Theme.alpha(group.tint, 0.22)
                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: 28
                                    source: Quickshell.iconPath(cell.modelData.icon, true)
                                    asynchronous: true
                                    Icon {
                                        anchors.centerIn: parent
                                        visible: parent.source.toString() === ""
                                        name: "apps"
                                        size: 24
                                    }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: cell.modelData.name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 11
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
        Text {
            anchors.centerIn: parent
            visible: root.groups.length === 0
            text: "Sin resultados"
            color: Theme.muted
            font.family: Theme.font.sans
        }
    }
}
