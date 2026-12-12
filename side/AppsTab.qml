// AppsTab: pestaña Apps del panel lateral. Buscador + grilla de 4 columnas.
// Escribir filtra (el buscador tiene el foco al abrir); Enter abre la primera.
// Las más usadas desde aquí aparecen primero.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 12

    readonly property var results: Apps.search(input.text)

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
                Keys.onReturnPressed: if (root.results.length > 0)
                    root.launch(root.results[0])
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

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        cellWidth: width / 4
        cellHeight: 88
        model: root.results
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            Rectangle {
                anchors.fill: parent
                anchors.margins: 6
                radius: 16
                color: Theme.alpha(Theme.overlay, ma.containsMouse ? 0.15 : (cell.index === 0 && input.text !== "" ? 0.12 : 0.08))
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
