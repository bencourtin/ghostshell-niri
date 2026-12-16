// DashPerf: pestaña Rendimiento.
//
//   4 tarjetas   CPU · GPU · VRAM · RAM, con anillo de uso; clic = elegir
//   historial    últimos 60 s de la elegida (48 barras)
//   procesos     los 4 que más la usan
//   pie          red, disco, potencia de la GPU y, en VRAM, liberar memoria

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 8

    readonly property string metric: IslandState.perfMetric
    readonly property var gpu: SysStats.gpu
    function gb(value: real): string {
        return value.toFixed(1).replace(".", ",");
    }
    function rate(bytes: real): string {
        return (bytes / 1048576).toFixed(1).replace(".", ",");
    }
    readonly property var cards: [
        {id: "cpu", label: "CPU", color: Theme.accent, pct: SysStats.cpu, sub: Sensors.cpuTemp >= 0 ? Sensors.cpuTemp + " °C" : "—"},
        {id: "gpu", label: "GPU", color: "#0f7a63", pct: gpu?.util ?? 0, sub: gpu ? gpu.temp + " °C" : "—"},
        {id: "vram", label: "VRAM", color: "#b4552d", pct: gpu ? Math.round(gpu.memUsed * 100 / gpu.memTotal) : 0, sub: gpu ? gb(gpu.memUsed / 1024) + "/" + Math.round(gpu.memTotal / 1024) + " GB" : "—"},
        {id: "ram", label: "RAM", color: "#3b63c4", pct: SysStats.ramTotal > 0 ? Math.round(SysStats.ramUsed * 100 / SysStats.ramTotal) : 0, sub: gb(SysStats.ramUsed) + "/" + SysStats.ramTotal.toFixed(0) + " GB"}
    ]
    readonly property var current: cards.find(c => c.id === metric) ?? cards[0]
    readonly property var history: SysStats.history[metric] ?? []

    // ---------- tarjetas ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            // Modelo fijo: las tarjetas no se recrean en cada muestra.
            model: 4
            delegate: Rectangle {
                id: card
                required property int index
                readonly property var info: root.cards[index]
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 72
                radius: 16
                color: Theme.alpha(Theme.overlay, pick.containsMouse ? 0.12 : 0.07)
                border.width: 1.5
                border.color: root.metric === info.id ? info.color : "transparent"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 6
                    spacing: 8
                    Item {
                        implicitWidth: 40
                        implicitHeight: 40
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeWidth: 4
                                strokeColor: Theme.alpha(Theme.overlay, 0.14)
                                fillColor: "transparent"
                                PathAngleArc { centerX: 20; centerY: 20; radiusX: 18; radiusY: 18; startAngle: 0; sweepAngle: 360 }
                            }
                            ShapePath {
                                strokeWidth: 4
                                strokeColor: card.info.color
                                fillColor: "transparent"
                                PathAngleArc { centerX: 20; centerY: 20; radiusX: 18; radiusY: 18; startAngle: -90; sweepAngle: card.info.pct * 3.6 }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: card.info.pct
                            color: Theme.text
                            font.family: Theme.font.mono
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }
                    Column {
                        Layout.fillWidth: true
                        Text {
                            text: card.info.label
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                        Text {
                            text: card.info.sub
                            color: Theme.muted
                            font.family: Theme.font.mono
                            font.pixelSize: 10
                        }
                    }
                }
                MouseArea {
                    id: pick
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: IslandState.perfMetric = card.info.id
                }
            }
        }
    }

    // ---------- historial ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: 80
        Column {
            x: 12
            y: 8
            width: parent.width - 24
            spacing: 4
            Item {
                width: parent.width
                height: 13
                Text {
                    text: root.current.label + " · últimos 60 s"
                    color: Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 10
                }
                Text {
                    anchors.right: parent.right
                    text: "pico " + (root.history.length ? Math.max(...root.history) : 0) + "%"
                    color: Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 10
                }
            }
            Item {
                id: chart
                width: parent.width
                height: 48
                Repeater {
                    model: 48
                    delegate: Rectangle {
                        required property int index
                        // Las muestras nuevas entran por la derecha.
                        readonly property int sample: index - (48 - root.history.length)
                        x: index * (chart.width + 2) / 48
                        width: (chart.width + 2) / 48 - 2
                        height: sample >= 0 ? Math.max(1, root.history[sample] * chart.height / 100) : 0
                        y: chart.height - height
                        radius: 2
                        color: root.current.color
                        opacity: index === 47 ? 1 : 0.55
                    }
                }
            }
        }
    }

    // ---------- procesos ----------
    Card {
        Layout.fillWidth: true
        Layout.fillHeight: true
        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            spacing: 0
            Repeater {
                model: 4
                delegate: RowLayout {
                    required property int index
                    readonly property var row: TopProcs.rows[index]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10
                    opacity: row ? 1 : 0
                    Text {
                        Layout.preferredWidth: 150
                        text: parent.row?.name ?? ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 5
                        radius: 3
                        color: Theme.alpha(Theme.overlay, 0.1)
                        Rectangle {
                            width: parent.parent.row ? parent.width * parent.parent.row.value / Math.max(0.01, TopProcs.rows[0]?.value ?? 0) : 0
                            height: 5
                            radius: 3
                            color: root.current.color
                        }
                    }
                    Text {
                        Layout.preferredWidth: 52
                        horizontalAlignment: Text.AlignRight
                        text: parent.row?.text ?? ""
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    // ---------- pie ----------
    RowLayout {
        Layout.fillWidth: true
        implicitHeight: Theme.size.hit
        component Foot: Text {
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        Row {
            Layout.fillWidth: true
            spacing: 4
            Icon { name: "download"; size: 13; color: Theme.muted }
            Foot { text: root.rate(SysStats.netDown) }
            Icon { name: "upload"; size: 13; color: Theme.muted }
            Foot { text: root.rate(SysStats.netUp) + " MB/s" }
        }
        Foot {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Disco / " + SysStats.disk + "%"
        }
        Foot {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "GPU " + (root.gpu?.power ?? "—") + " W"
        }
        Rectangle {
            visible: root.metric === "vram"
            implicitHeight: Theme.size.hit
            implicitWidth: free.implicitWidth + 28
            radius: 22
            color: Theme.alpha(Theme.overlay, area.containsMouse ? 0.08 : 0)
            border.width: 1
            border.color: Theme.alpha(Theme.overlay, 0.2)
            Text {
                id: free
                anchors.centerIn: parent
                text: "Liberar VRAM"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    IslandState.closeDash();
                    Panels.open("vram", "");
                }
            }
        }
    }
}
