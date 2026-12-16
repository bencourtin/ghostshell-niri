// TrayMenuEntries: un nivel del menú D-Bus de una app de la bandeja.
//
// Las entradas vienen de la app (no se inventan ni se traducen). Un submenú se
// despliega debajo de su fila cargando otra copia de este archivo; por eso usa
// Loader: un componente QML no puede contenerse a sí mismo directamente.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

ColumnLayout {
    id: root

    property var menu: null   // SystemTrayItem.menu o una entrada con submenú
    property int depth: 0
    signal done               // se eligió algo que cierra el menú

    spacing: 0

    QsMenuOpener {
        id: opener
        menu: root.menu
    }

    // Quita las marcas de atajo de D-Bus: "_Archivo" -> "Archivo". Un guion
    // bajo literal llega duplicado ("mi__juego" -> "mi_juego").
    function clean(text: string): string {
        return text.replace(/__|_/g, m => m === "__" ? "_" : "");
    }

    Repeater {
        model: opener.children

        delegate: ColumnLayout {
            id: entry
            required property var modelData
            readonly property string label: root.clean(modelData.text)
            readonly property bool checkable: modelData.buttonType !== QsMenuButtonType.None
            readonly property bool checked: modelData.checkState === Qt.Checked
            property bool expanded: false

            Layout.fillWidth: true
            spacing: 0

            Rectangle {
                visible: entry.modelData.isSeparator
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                implicitHeight: 1
                color: Theme.alpha(Theme.overlay, 0.16)
            }

            Rectangle {
                visible: !entry.modelData.isSeparator
                Layout.fillWidth: true
                implicitHeight: 40
                radius: 12
                opacity: entry.modelData.enabled ? 1 : 0.45
                color: Theme.alpha(Theme.overlay, ma.containsMouse && entry.modelData.enabled ? 0.08 : 0)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12 + 16 * root.depth
                    anchors.rightMargin: 12
                    spacing: 10

                    // Casilla (cuadrada) u opción única (redonda).
                    Rectangle {
                        visible: entry.checkable
                        implicitWidth: 16
                        implicitHeight: 16
                        radius: entry.modelData.buttonType === QsMenuButtonType.RadioButton ? 8 : 5
                        color: entry.checked ? Theme.accent : "transparent"
                        border.width: entry.checked ? 0 : 1.5
                        border.color: Theme.muted
                        Icon {
                            anchors.centerIn: parent
                            visible: entry.checked
                            name: "check"
                            size: 12
                            color: Theme.accentFg
                        }
                    }
                    IconImage {
                        visible: !entry.checkable && entry.modelData.icon !== ""
                        implicitSize: 16
                        source: entry.modelData.icon
                    }
                    Text {
                        Layout.fillWidth: true
                        text: entry.label
                        elide: Text.ElideRight
                        // Salir se distingue en "warm"; el texto es el de la app.
                        color: /^(quit|exit|salir)\b/i.test(entry.label) ? Theme.warm : Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: Theme.font.body
                    }
                    Icon {
                        visible: entry.modelData.hasChildren
                        name: entry.expanded ? "chevron-down" : "chevron-right"
                        size: 14
                        color: Theme.muted
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: entry.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!entry.modelData.enabled)
                            return;
                        if (entry.modelData.hasChildren) {
                            entry.expanded = !entry.expanded;
                            return;
                        }
                        const keepOpen = entry.checkable;
                        entry.modelData.triggered();
                        if (!keepOpen)
                            root.done();
                    }
                }
            }

            Loader {
                id: sub
                Layout.fillWidth: true
                active: entry.expanded
                visible: active
                onActiveChanged: if (active)
                    setSource("TrayMenuEntries.qml", {menu: entry.modelData, depth: root.depth + 1})
                Connections {
                    target: sub.item
                    function onDone() {
                        root.done();
                    }
                }
            }
        }
    }
}
