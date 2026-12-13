// ClipPanel: historial del portapapeles (mockup). Clic copia; Intro copia y
// cierra; ↑↓ elige, Ctrl+P fija, Ctrl+Supr borra, Esc cierra.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Glass {
    id: root
    radius: 28
    implicitHeight: 28 + Theme.size.hit * 2 + 16 + (list.count ? Math.min(400, list.contentHeight) : 60)

    readonly property var results: {
        const q = input.text.trim().toLowerCase();
        return q ? Clipboard.entries.filter(e => e.preview.toLowerCase().includes(q)) : Clipboard.entries;
    }
    property bool confirmWipe: false

    function focusSearch() { input.forceActiveFocus(); }
    function current(): var { return results[Math.max(0, list.currentIndex)]; }

    Component.onCompleted: {
        Clipboard.copied = "";
        Clipboard.refresh();
    }
    // Al fijar o borrar se conserva la posición en la lista.
    onResultsChanged: list.currentIndex = Math.max(0, Math.min(list.currentIndex, results.length - 1))

    MouseArea { anchors.fill: parent }

    component SideButton: Rectangle {
        id: side
        property string glyph
        property bool on: false
        property string label
        signal clicked
        implicitWidth: Theme.size.hit
        radius: 12
        color: on ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.overlay, area.containsMouse ? 0.1 : 0)
        Text {
            anchors.centerIn: parent
            text: side.glyph
            color: side.on ? Theme.accent : Theme.muted
            font.pixelSize: 17
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: side.clicked()
        }
        Accessible.name: label
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.size.hit
            radius: 14
            color: Theme.alpha(Theme.overlay, 0.06)
            border.width: 1
            border.color: Theme.alpha(Theme.overlay, 0.22)
            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: Theme.text
                selectionColor: Theme.alpha(Theme.accent, 0.4)
                font.family: Theme.font.sans
                font.pixelSize: 14
                onTextChanged: {
                    list.currentIndex = 0;
                    list.positionViewAtBeginning();
                }
                Keys.onPressed: event => {
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    const entry = root.current();
                    if (event.key === Qt.Key_Escape)
                        Panels.close();
                    else if (event.key === Qt.Key_Down)
                        list.incrementCurrentIndex();
                    else if (event.key === Qt.Key_Up)
                        list.decrementCurrentIndex();
                    else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && entry) {
                        Clipboard.copy(entry.id);
                        Panels.close();
                    } else if (ctrl && event.key === Qt.Key_P && entry)
                        Clipboard.pin(entry.id);
                    else if (ctrl && event.key === Qt.Key_Delete && entry)
                        Clipboard.remove(entry.id);
                    else
                        return;
                    event.accepted = true;
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !input.text
                    text: "Buscar en el historial…"
                    color: Theme.muted
                    font: input.font
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: list.count === 0
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: input.text ? "Sin resultados" : "Todavía no hay nada copiado"
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 13
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: count > 0
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationWraps: true
            highlightMoveDuration: 0
            model: root.results

            delegate: RowLayout {
                id: row
                required property var modelData
                required property int index
                readonly property bool image: modelData.kind === "image"
                width: list.width
                height: image ? 58 : Theme.size.hit
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: Theme.alpha(Theme.overlay, row.index === list.currentIndex || area.containsMouse ? 0.14 : 0.07)
                    border.width: row.index === list.currentIndex ? 1 : 0
                    border.color: Theme.accent
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            list.currentIndex = row.index;
                            Clipboard.copy(row.modelData.id);
                        }
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12
                        Image {
                            visible: row.image
                            Layout.preferredWidth: 64
                            Layout.preferredHeight: 46
                            source: row.image ? "file://" + row.modelData.path : ""
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            sourceSize.width: 128
                        }
                        Text {
                            visible: !row.image
                            text: /^https?:\/\//.test(row.modelData.preview) ? "↗" : "¶"
                            color: Theme.muted
                            font.family: Theme.font.mono
                            font.pixelSize: 14
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.preview
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            color: Theme.text
                            font.family: Theme.font.mono
                            font.pixelSize: 12
                        }
                        Text {
                            visible: Clipboard.copied === row.modelData.id
                            text: "copiado"
                            color: Theme.accent
                            font.family: Theme.font.sans
                            font.pixelSize: 11
                        }
                    }
                }
                SideButton {
                    Layout.fillHeight: true
                    glyph: "★"
                    label: "Fijar"
                    on: row.modelData.pinned
                    onClicked: Clipboard.pin(row.modelData.id)
                }
                SideButton {
                    Layout.fillHeight: true
                    glyph: "×"
                    label: "Borrar"
                    onClicked: Clipboard.remove(row.modelData.id)
                }
            }
        }

        // Dos clics: borrar el historial no se puede deshacer.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.size.hit
            radius: 14
            color: root.confirmWipe ? Theme.danger : Theme.alpha(Theme.overlay, wipeArea.containsMouse ? 0.08 : 0)
            border.width: 1
            border.color: Theme.alpha(Theme.overlay, 0.18)
            Text {
                anchors.centerIn: parent
                text: root.confirmWipe ? "Pulsa otra vez para borrar" : "Borrar todo lo no fijado"
                color: root.confirmWipe ? Theme.dangerFg : Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            MouseArea {
                id: wipeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.confirmWipe)
                        Clipboard.wipe();
                    root.confirmWipe = !root.confirmWipe;
                }
            }
            Timer {
                running: root.confirmWipe
                interval: 4000
                onTriggered: root.confirmWipe = false
            }
        }
    }
}
