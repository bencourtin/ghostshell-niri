// BoardView: aviso de placa conectada, con monitor serie (mockup).
//
// Dos formas: el aviso al enchufarla (IslandState "serial", se va solo) y la
// vista abierta (Panels "board"), donde vive el monitor: se queda hasta cerrarla,
// y al cerrarla se suelta el puerto.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services

Item {
    id: root

    readonly property bool opened: Panels.current === "board"
    readonly property string dev: opened ? DevInfo.board : (IslandState.payload ?? "")
    readonly property bool present: DevInfo.serial.includes(dev)
    readonly property bool monitoring: opened && DevInfo.monitor
    property var lines: []
    property bool copied: false

    // Quita secuencias de color y caracteres de control que mandan las placas.
    function clean(text: string): string {
        return text.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").replace(/[\x00-\x08\x0b-\x1f\x7f]/g, "").slice(0, 200);
    }
    onDevChanged: {
        lines = [];
        copied = false;
    }

    function toggleMonitor() {
        if (opened) {
            DevInfo.monitor = !DevInfo.monitor;
            return;
        }
        // Del aviso pasajero a la vista que se queda. Se abre antes de quitar el
        // aviso: así este componente sigue vivo.
        DevInfo.board = dev;
        DevInfo.monitor = true;
        Panels.open("board", "");
        IslandState.dismiss();
    }

    Process {
        running: root.monitoring && root.dev !== "" && root.present
        command: ["setpriv", "--pdeathsig", "TERM", "/usr/bin/python3", "-I", Quickshell.shellPath("scripts/serial-monitor.py"),
            "--solo-lectura", root.dev, String(Config.dashboard.serialBaud)]
        onRunningChanged: if (running)
            root.lines = []
        stdout: SplitParser {
            onRead: line => root.lines = root.lines.concat([root.clean(line)]).filter(l => l !== "").slice(-4)
        }
    }

    HoverHandler {
        // Con el puntero encima, el aviso no se va.
        onHoveredChanged: IslandState.hold(hovered)
    }

    component Action: Rectangle {
        id: action
        property string label
        property bool primary: false
        property bool available: true
        signal clicked
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Theme.size.hit
        radius: 14
        opacity: available ? 1 : 0.4
        color: primary ? Theme.accent : Theme.alpha(Theme.overlay, area.containsMouse && available ? 0.08 : 0)
        border.width: primary ? 0 : 1
        border.color: Theme.alpha(Theme.overlay, 0.18)
        Text {
            anchors.centerIn: parent
            text: action.label
            color: action.primary ? Theme.accentFg : Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
            font.weight: Font.Medium
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: action.available ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (action.available)
                action.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        spacing: 10

        Text {
            text: root.present ? "PLACA CONECTADA" : "PLACA DESCONECTADA"
            color: Theme.warm
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        Text {
            Layout.fillWidth: true
            text: root.dev || "sin placa"
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 16
            font.bold: true
        }
        Text {
            Layout.fillWidth: true
            text: (DevInfo.serialInfo[root.dev] || "Puerto serie") + " · " + Config.dashboard.serialBaud + " baud"
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 13
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.monitoring
            radius: 12
            color: "#17150f"
            clip: true
            Column {
                x: 12
                y: 8
                width: parent.width - 24
                Repeater {
                    model: root.lines.length ? root.lines : ["esperando datos…"]
                    delegate: Text {
                        required property string modelData
                        width: parent.width
                        text: modelData
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: "#d8e8b8"
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                        lineHeight: 1.3
                    }
                }
            }
        }
        Item {
            Layout.fillHeight: true
            visible: !root.monitoring
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Action {
                label: root.monitoring ? "Cerrar monitor" : "Monitor serial"
                primary: true
                available: root.present || root.monitoring
                onClicked: root.toggleMonitor()
            }
            Action {
                label: root.copied ? "Ruta copiada" : "Copiar ruta"
                available: root.dev !== ""
                onClicked: {
                    Quickshell.clipboardText = root.dev;
                    root.copied = true;
                }
            }
        }
    }
}
