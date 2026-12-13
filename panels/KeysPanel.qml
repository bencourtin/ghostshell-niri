// KeysPanel: chuleta de atajos, centrada (mockup). Se abre con > atajos,
// Ajustes > Atajos o `qs ipc ... call panels toggle keys`. Esc cierra.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components
import "../services/Binds.js" as Parse

Glass {
    id: root
    radius: 28
    implicitHeight: 36 + Theme.size.hit + 12 + (body.visible ? body.contentHeight : note.implicitHeight + 24) + (problem.visible ? problem.implicitHeight + 12 : 0)

    readonly property var groups: Parse.groups(Binds.binds, input.text)
    readonly property int columnCount: width < 560 ? 1 : (width < 820 ? 2 : 3)

    function focusSearch() {
        input.forceActiveFocus();
    }
    function scroll(delta: real) {
        body.contentY = Math.max(0, Math.min(body.contentHeight - body.height, body.contentY + delta));
    }

    Component.onCompleted: Binds.reload()

    MouseArea { anchors.fill: parent }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Text {
                text: "Atajos"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 18
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: Binds.path ? "leídos de " + Binds.path : ""
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            Rectangle {
                Layout.preferredWidth: Math.min(240, root.width * 0.35)
                implicitHeight: Theme.size.hit
                radius: 22
                color: Theme.alpha(Theme.overlay, 0.06)
                border.width: 1
                border.color: input.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.22)
                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.4)
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    onTextChanged: body.contentY = 0
                    Keys.onEscapePressed: Panels.close()
                    Keys.onUpPressed: root.scroll(-80)
                    Keys.onDownPressed: root.scroll(80)
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_PageUp)
                            root.scroll(-body.height);
                        else if (event.key === Qt.Key_PageDown)
                            root.scroll(body.height);
                        else
                            return;
                        event.accepted = true;
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !input.text
                        text: "Buscar…"
                        color: Theme.muted
                        font: input.font
                    }
                }
            }
            RoundIconButton {
                implicitWidth: Theme.size.hit
                implicitHeight: Theme.size.hit
                icon: "close"
                onClicked: Panels.close()
            }
        }

        Text {
            id: problem
            Layout.fillWidth: true
            visible: Binds.warnings.length > 0
            text: "Lista incompleta: " + Binds.warnings.join(" · ")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: Theme.danger
            font.family: Theme.font.sans
            font.pixelSize: 12
        }

        Text {
            id: note
            Layout.fillWidth: true
            visible: root.groups.length === 0
            horizontalAlignment: Text.AlignHCenter
            text: Binds.loading ? "Leyendo…" : (input.text ? "Sin resultados" : "No hay atajos")
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 13
        }

        Flickable {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.groups.length > 0
            clip: true
            contentHeight: grid.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            RowLayout {
                id: grid
                width: body.width
                spacing: 12
                Repeater {
                    model: Parse.columns(root.groups, root.columnCount)
                    delegate: ColumnLayout {
                        id: column
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignTop
                        spacing: 12
                        Repeater {
                            model: column.modelData
                            delegate: Rectangle {
                                id: card
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: rows.implicitHeight + 24
                                radius: 18
                                color: Theme.alpha(Theme.overlay, 0.07)
                                ColumnLayout {
                                    id: rows
                                    x: 12
                                    y: 12
                                    width: parent.width - 24
                                    spacing: 2
                                    Text {
                                        text: card.modelData.name
                                        bottomPadding: 4
                                        color: Theme.accent
                                        font.family: Theme.font.sans
                                        font.pixelSize: 13
                                        font.bold: true
                                    }
                                    Repeater {
                                        model: card.modelData.rows
                                        delegate: RowLayout {
                                            id: line
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.minimumHeight: 34
                                            spacing: 8
                                            Text {
                                                Layout.fillWidth: true
                                                text: line.modelData.what
                                                textFormat: Text.PlainText
                                                wrapMode: Text.Wrap
                                                color: Theme.text
                                                font.family: Theme.font.sans
                                                font.pixelSize: 12
                                            }
                                            Column {
                                                // Tope para que la descripción nunca quede aplastada.
                                                readonly property real limit: line.width * 0.62
                                                id: chipColumn
                                                spacing: 3
                                                Layout.topMargin: 3
                                                Layout.bottomMargin: 3
                                                Repeater {
                                                    model: line.modelData.chips
                                                    delegate: Rectangle {
                                                        id: chip
                                                        required property string modelData
                                                        anchors.right: parent.right
                                                        width: Math.min(cap.implicitWidth + 16, chipColumn.limit)
                                                        height: cap.height + 6
                                                        radius: 8
                                                        color: Theme.surface
                                                        border.width: 1
                                                        border.color: Theme.alpha(Theme.overlay, 0.18)
                                                        Text {
                                                            id: cap
                                                            anchors.centerIn: parent
                                                            width: Math.min(implicitWidth, chipColumn.limit - 16)
                                                            wrapMode: Text.Wrap
                                                            horizontalAlignment: Text.AlignRight
                                                            text: chip.modelData
                                                            textFormat: Text.PlainText
                                                            color: Theme.text
                                                            font.family: Theme.font.mono
                                                            font.pixelSize: 11
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
