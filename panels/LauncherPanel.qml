import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

Glass {
    id: root
    radius: 28
    implicitHeight: 28 + 52 + 16 + hints.implicitHeight + Math.min(310, Math.max(48, list.contentHeight))
    readonly property var results: Launcher.results(input.text)
    function focusSearch() { input.forceActiveFocus(); }

    MouseArea { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 14
            border.width: 1
            border.color: Theme.alpha(Theme.overlay, 0.22)
            color: Theme.surface2
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                Icon { name: "search"; color: Theme.accent }
                TextInput {
                    id: input
                    Layout.fillWidth: true
                    focus: true
                    clip: true
                    color: Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.4)
                    font.family: Theme.font.sans
                    font.pixelSize: 16
                    onTextChanged: {
                        list.currentIndex = 0;
                        list.positionViewAtBeginning();
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !input.text
                        text: "Apps, ventanas, cálculo o > comando"
                        color: Theme.muted
                        font: input.font
                    }
                    Keys.onPressed: ev => {
                        const ctrl = ev.modifiers & Qt.ControlModifier;
                        if (ev.key === Qt.Key_Escape)
                            Panels.close();
                        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter)
                            Launcher.activate(root.results[Math.max(0, list.currentIndex)]);
                        else if (ev.key === Qt.Key_Down || ev.key === Qt.Key_Tab || (ctrl && ev.key === Qt.Key_J))
                            list.incrementCurrentIndex();
                        else if (ev.key === Qt.Key_Up || ev.key === Qt.Key_Backtab || (ctrl && ev.key === Qt.Key_K))
                            list.decrementCurrentIndex();
                        else return;
                        ev.accepted = true;
                    }
                }
            }
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            keyNavigationWraps: true
            model: root.results
            delegate: Column {
                id: row
                required property var modelData
                required property int index
                width: list.width
                Text {
                    visible: row.index === 0 || root.results[row.index - 1]?.group !== row.modelData.group
                    text: row.modelData.group
                    leftPadding: 12
                    topPadding: 6
                    bottomPadding: 4
                    font.family: Theme.font.sans
                    font.bold: true
                    color: Theme.muted
                }
                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 14
                    color: Theme.alpha(Theme.accent, row.ListView.isCurrentItem ? 0.18 : hover.hovered ? 0.09 : 0)
                    HoverHandler { id: hover }
                    TapHandler { onTapped: Launcher.activate(row.modelData) }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        IconImage {
                            visible: row.modelData.kind === "app"
                            implicitSize: 28
                            source: visible ? Quickshell.iconPath(row.modelData.app.icon, true) : ""
                            Icon {
                                anchors.centerIn: parent
                                visible: parent.source.toString() === ""
                                name: "apps"
                                size: 24
                            }
                        }
                        Icon {
                            visible: row.modelData.kind !== "app"
                            name: row.modelData.kind === "calc" ? "calculator" : row.modelData.kind === "window" ? "window" : row.modelData.kind === "chat" ? "chat" : "terminal"
                            size: 20
                            color: Theme.accent
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: 14
                        }
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: list.count === 0
                text: "Sin resultados"
                color: Theme.muted
                font.family: Theme.font.sans
            }
        }
        Text {
            id: hints
            Layout.leftMargin: 8
            text: "↑↓ mover · Intro seleccionar · Esc cerrar"
            font.family: Theme.font.mono
            font.pixelSize: 11
            color: Theme.muted
        }
    }
}
