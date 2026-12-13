// DashPerf: pestaña Rendimiento. CPU, RAM, GPU y disco, cada 2 s
// (SysStats mide solo mientras el dashboard está abierto).

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 10

    readonly property var rows: [
        ["CPU", SysStats.cpu, SysStats.cpu + "%" + (Sensors.cpuTemp >= 0 ? " · " + Sensors.cpuTemp + "°C" : ""), Theme.accent],
        ["RAM", SysStats.ramTotal > 0 ? SysStats.ramUsed / SysStats.ramTotal * 100 : 0, SysStats.ramUsed.toFixed(1) + " / " + SysStats.ramTotal.toFixed(0) + " GB", Theme.colors.secondary],
        ["GPU", SysStats.gpu?.util ?? 0, SysStats.gpu ? SysStats.gpu.util + "% · " + SysStats.gpu.temp + "°C · " + (SysStats.gpu.memUsed / 1024).toFixed(1) + "/" + (SysStats.gpu.memTotal / 1024).toFixed(0) + " GB" : "—", Theme.colors.tertiary],
        ["Disco /", SysStats.disk, SysStats.disk + "%", Theme.warm]
    ]

    Repeater {
        // Modelo fijo: las tarjetas no se recrean en cada muestra, solo cambian.
        model: 4
        delegate: Card {
            required property int index
            readonly property var modelData: root.rows[index]
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 10
                anchors.bottomMargin: 12
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: modelData[0]
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: Theme.font.body
                    }
                    Text {
                        text: modelData[2]
                        color: Theme.muted
                        font.family: Theme.font.mono
                        font.pixelSize: 12
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 8
                    radius: 4
                    color: Theme.alpha(Theme.overlay, 0.12)
                    Rectangle {
                        width: parent.width * Math.min(1, modelData[1] / 100)
                        height: 8
                        radius: 4
                        color: modelData[3]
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
}
