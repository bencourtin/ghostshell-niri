import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageStorage: disco principal y en qué se usa.
//   Barra       usado por categoría (colores) + libre
//   Categorías  plegables; "Modelos de IA" lista cada modelo con su tamaño y
//               un botón Eliminar que pide confirmación (segundo clic);
//               "Entornos virtuales" lista cada venv, del más grande al menor
//   Abajo       recalcular

ColumnLayout {
    id: root
    spacing: 12

    property var open: ({})
    property string asking: ""   // ruta del modelo que espera confirmación

    Component.onCompleted: Storage.scan()

    // Un color por categoría, todos del tema.
    function colorOf(id: string): color {
        return ({
                sys: Theme.colors.secondary,
                games: Theme.colors.tertiary,
                ai: Theme.accent,
                dev: Theme.colors.primaryContainer,
                venv: Theme.colors.tertiaryContainer,
                media: Theme.warm,
                cache: Theme.danger,
                other: Theme.outline
            })[id] ?? Theme.outline;
    }

    Section {
        title: "Disco principal · " + Storage.fmt(Storage.total)
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: Storage.fmt(Storage.used) + " usados"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
            }
            Text {
                text: Storage.fmt(Storage.free) + " libres" + (Storage.scanning ? " · midiendo…" : "")
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 12
            }
        }
        // Barra por categorías: cada tramo mide su parte del total del disco.
        Rectangle {
            id: bar
            Layout.fillWidth: true
            implicitHeight: 14
            radius: 7
            color: Theme.alpha(Theme.overlay, 0.12)
            clip: true
            Row {
                anchors.fill: parent
                Repeater {
                    model: Storage.categories
                    delegate: Rectangle {
                        required property var modelData
                        height: bar.height
                        width: Storage.total > 0 ? bar.width * modelData.bytes / Storage.total : 0
                        color: root.colorOf(modelData.id)
                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.anim.slow
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }
    }

    Repeater {
        model: Storage.categories
        delegate: Rectangle {
            id: cat
            required property var modelData
            readonly property bool expanded: root.open[modelData.id] === true
            Layout.fillWidth: true
            implicitHeight: catCol.implicitHeight
            radius: 14
            color: Theme.alpha(Theme.overlay, 0.06)

            ColumnLayout {
                id: catCol
                width: parent.width
                spacing: 0

                // Cabecera: punto de color, nombre, tamaño, ▾.
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12
                        Rectangle {
                            implicitWidth: 10
                            implicitHeight: 10
                            radius: 5
                            color: root.colorOf(cat.modelData.id)
                        }
                        Text {
                            Layout.fillWidth: true
                            text: cat.modelData.name
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: Theme.font.body
                        }
                        Text {
                            text: Storage.fmt(cat.modelData.bytes)
                            color: Theme.text
                            font.family: Theme.font.mono
                            font.pixelSize: 12
                        }
                        Icon {
                            name: cat.expanded ? "chevron-up" : "chevron-down"
                            size: 14
                            color: Theme.muted
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const o = Object.assign({}, root.open);
                            o[cat.modelData.id] = !cat.expanded;
                            root.open = o;
                        }
                    }
                }

                // Detalle.
                ColumnLayout {
                    visible: cat.expanded
                    Layout.fillWidth: true
                    Layout.leftMargin: 36
                    Layout.rightMargin: 14
                    Layout.bottomMargin: 12
                    spacing: 6

                    Text {
                        visible: cat.modelData.items.length === 0
                        text: cat.modelData.id === "ai" ? "No hay modelos (Hugging Face ni Ollama)" : "Nada medido"
                        color: Theme.muted
                        font.family: Theme.font.sans
                        font.pixelSize: 12
                    }

                    Repeater {
                        model: cat.modelData.items
                        delegate: Item {
                            id: it
                            required property var modelData
                            readonly property bool ask: root.asking === (modelData.path ?? "")
                            Layout.fillWidth: true
                            implicitHeight: 48
                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theme.alpha(Theme.overlay, 0.08)
                            }
                            RowLayout {
                                anchors.fill: parent
                                spacing: 10
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: it.modelData.name
                                        elide: Text.ElideMiddle
                                        color: Theme.text
                                        font.family: Theme.font.mono
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        text: it.modelData.where
                                        color: Theme.muted
                                        font.family: Theme.font.sans
                                        font.pixelSize: 11
                                    }
                                }
                                Text {
                                    text: it.modelData.bytes < 0 ? "…" : Storage.fmt(it.modelData.bytes)
                                    color: Theme.text
                                    font.family: Theme.font.mono
                                    font.pixelSize: 12
                                }
                                // Eliminar con confirmación (solo modelos de IA).
                                Rectangle {
                                    visible: it.modelData.deletable
                                    implicitHeight: Theme.size.hit
                                    implicitWidth: delText.implicitWidth + 24
                                    radius: 12
                                    color: it.ask ? Theme.warm : (dm.containsMouse ? Theme.alpha(Theme.warm, 0.12) : "transparent")
                                    border.width: 1
                                    border.color: Theme.warm
                                    Text {
                                        id: delText
                                        anchors.centerIn: parent
                                        text: it.ask ? "¿Seguro?" : "Eliminar"
                                        color: it.ask ? Theme.warmFg : Theme.warm
                                        font.family: Theme.font.sans
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                    }
                                    MouseArea {
                                        id: dm
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (it.ask) {
                                                root.asking = "";
                                                Storage.remove(it.modelData);
                                            } else {
                                                root.asking = it.modelData.path;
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

    OptionRow {
        name: "Volver a medir"
        value: Storage.scanning ? "midiendo…" : "ejecutar"
        available: !Storage.scanning
        onClicked: Storage.scan()
    }
}
