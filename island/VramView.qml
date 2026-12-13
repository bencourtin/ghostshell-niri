// VramView: reparto de la memoria de la GPU (desde "Detalle" del menú).

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    id: root
    readonly property real total: SysStats.gpu?.memTotal ?? 0
    function gb(mb: real): string {
        return (mb / 1024).toFixed(1).replace(".", ",") + " GB";
    }
    function tint(kind: string): color {
        return kind === "llm" ? Theme.accent : (kind === "game" ? Theme.warm : Theme.muted);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 10
        anchors.bottomMargin: 10
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "VRAM · " + (SysStats.gpu?.name ?? "GPU").replace("NVIDIA GeForce ", "")
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 14
                font.weight: Font.Bold
            }
            Text {
                text: root.total ? root.gb(SysStats.gpu.memUsed) + " de " + Math.round(root.total / 1024) + " GB" : "—"
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 12
            }
            RoundIconButton { icon: "close"; tooltip: "Cerrar"; onClicked: Panels.close() }
        }
        // Barra por tramos.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 10
            radius: 5
            color: Theme.alpha(Theme.overlay, 0.12)
            Row {
                Repeater {
                    model: Vram.rows.length
                    delegate: Rectangle {
                        required property int index
                        readonly property var row: Vram.rows[index]
                        width: root.total && row ? (root.width - 36) * row.mb / root.total : 0
                        height: 10
                        color: row ? root.tint(row.kind) : "transparent"
                    }
                }
            }
        }
        Repeater {
            model: Vram.rows.length
            delegate: RowLayout {
                required property int index
                readonly property var row: Vram.rows[index]
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    implicitWidth: 10
                    implicitHeight: 10
                    radius: 5
                    color: parent.row ? root.tint(parent.row.kind) : "transparent"
                }
                Text {
                    Layout.fillWidth: true
                    text: parent.row?.name ?? ""
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
                Text {
                    text: parent.row ? root.gb(parent.row.mb) : ""
                    color: Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
            }
        }
        Item { Layout.fillHeight: true }
        Rectangle {
            readonly property bool canReload: Vram.models.length === 0 && Vram.unloaded.length > 0
            readonly property bool usable: Vram.ollamaUp && (Vram.models.length > 0 || canReload)
            Layout.fillWidth: true
            implicitHeight: Theme.size.hit
            radius: 14
            color: Theme.alpha(Theme.overlay, 0.08)
            opacity: usable ? 1 : 0.45
            Text {
                anchors.centerIn: parent
                text: !Vram.ollamaUp ? "Ollama no responde" : (parent.canReload ? "Modelo descargado · volver a cargar" : (Vram.models.length ? "Descargar modelo" : "Sin modelo cargado"))
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            MouseArea {
                anchors.fill: parent
                enabled: parent.usable
                cursorShape: Qt.PointingHandCursor
                onClicked: parent.canReload ? Vram.reload() : Vram.unload()
            }
        }
    }
}
