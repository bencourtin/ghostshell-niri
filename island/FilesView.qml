// FilesView: la bandeja de archivos en la isla.
//
// Cada fila se puede arrastrar a otra ventana (text/uri-list), mandar al chat
// o quitar. Soltar más archivos encima los añade (ver CenterIsland).

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    id: root
    property string output

    component TextButton: Item {
        id: button
        property string label
        property string icon
        property color tint: Theme.muted
        signal clicked
        implicitWidth: icon ? Theme.size.hit : caption.implicitWidth + 20
        implicitHeight: Theme.size.hit
        Icon {
            anchors.centerIn: parent
            visible: button.icon !== ""
            name: button.icon
            size: 16
            color: button.tint
        }
        Text {
            id: caption
            anchors.centerIn: parent
            text: button.label
            color: button.tint
            font.family: Theme.font.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            implicitHeight: Theme.size.hit
            spacing: 8
            Text {
                text: "Bandeja"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 14
                font.weight: Font.Bold
            }
            Text {
                text: FileTray.files.length + (FileTray.files.length === 1 ? " archivo" : " archivos")
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            Item { Layout.fillWidth: true }
            TextButton {
                label: "Vaciar"
                onClicked: FileTray.clear()
            }
            RoundIconButton {
                icon: "close"
                tooltip: "Cerrar bandeja"
                onClicked: IslandState.filesOpen = false
            }
        }

        Repeater {
            model: FileTray.files
            delegate: Rectangle {
                id: row
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 48
                radius: 14
                color: Theme.alpha(Theme.overlay, drag.containsMouse ? 0.12 : 0.07)

                // Zona de arrastre: ícono y nombre.
                Item {
                    id: handle
                    anchors.left: parent.left
                    anchors.right: actions.left
                    height: parent.height
                    Drag.active: drag.drag.active
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({"text/uri-list": FileTray.toUri(row.modelData.path) + "\r\n"})

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        spacing: 10
                        Rectangle {
                            implicitWidth: 34
                            implicitHeight: 34
                            radius: 10
                            color: Theme.alpha(Theme.accent, 0.2)
                            Text {
                                anchors.centerIn: parent
                                text: FileTray.extension(row.modelData.name).slice(0, 3) || "·"
                                color: Theme.accent
                                font.family: Theme.font.mono
                                font.pixelSize: 10
                                font.weight: Font.Bold
                            }
                        }
                        Column {
                            Layout.fillWidth: true
                            Text {
                                width: parent.width
                                text: row.modelData.name
                                textFormat: Text.PlainText
                                elide: Text.ElideMiddle
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: FileTray.sizeText(row.modelData.size)
                                color: Theme.muted
                                font.family: Theme.font.mono
                                font.pixelSize: 10
                            }
                        }
                    }
                }
                MouseArea {
                    id: drag
                    anchors.fill: handle
                    hoverEnabled: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    drag.target: ghost
                    onPressed: ghost.x = ghost.y = 0
                }
                Item { id: ghost }

                Row {
                    id: actions
                    anchors.right: parent.right
                    anchors.rightMargin: 2
                    anchors.verticalCenter: parent.verticalCenter
                    TextButton {
                        label: "Al chat"
                        tint: Theme.accent
                        onClicked: {
                            FileTray.attach(row.modelData);
                            IslandState.filesOpen = false;
                            Panels.open("side:chat", root.output);
                        }
                    }
                    TextButton {
                        icon: "close"
                        onClicked: FileTray.remove(row.modelData.path)
                    }
                }
            }
        }

        // Zona de destino (soltar en cualquier parte de la isla sirve igual).
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 56
            radius: 14
            color: Theme.alpha(Theme.accent, 0.08)
            border.width: 1.5
            border.color: Theme.alpha(Theme.accent, 0.55)
            Text {
                anchors.centerIn: parent
                text: "Suelta archivos aquí"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
        Item { Layout.fillHeight: true }
    }
}
