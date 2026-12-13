// Dashboard: la isla expandida (560×400) con cuatro pestañas.
//   Resumen · Media · Rendimiento · Dev
// Pestaña activa en IslandState.dashTab. Teclas: ←/→ cambian de pestaña
// (las recibe la capa de paneles, que tiene el teclado; ver PanelLayer).

import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root

    readonly property var tabs: [["sum", "Resumen"], ["media", "Media"], ["perf", "Rendimiento"], ["dev", "Dev"]]

    // Mientras el dashboard está abierto, medir CPU/RAM/GPU.
    Component.onCompleted: SysStats.watchers++
    Component.onDestruction: SysStats.watchers--

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // ---------- pestañas ----------
        Item {
            Layout.fillWidth: true
            implicitHeight: Theme.size.hit
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.alpha(Theme.overlay, 0.14)
            }
            RowLayout {
                anchors.fill: parent
                spacing: 0
                Repeater {
                    model: root.tabs
                    delegate: Item {
                        id: tab
                        required property var modelData
                        readonly property bool on: IslandState.dashTab === modelData[0]
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Text {
                            anchors.centerIn: parent
                            text: tab.modelData[1]
                            color: tab.on ? Theme.accent : (ma.containsMouse ? Theme.text : Theme.muted)
                            font.family: Theme.font.sans
                            font.pixelSize: Theme.font.body
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: IslandState.dashTab = tab.modelData[0]
                        }
                    }
                }
            }
            // Subrayado que se desliza a la pestaña activa.
            Rectangle {
                anchors.bottom: parent.bottom
                height: 2
                width: parent.width / 4
                x: width * root.tabs.findIndex(t => t[0] === IslandState.dashTab)
                color: Theme.accent
                Behavior on x {
                    NumberAnimation {
                        duration: Theme.anim.normal
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.anim.standard
                    }
                }
            }
        }

        // ---------- contenido ----------
        Loader {
            id: page
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: ({
                    sum: sumComp,
                    media: mediaComp,
                    perf: perfComp,
                    dev: devComp
                })[IslandState.dashTab]
            onLoaded: {
                item.opacity = 0;
                fade.restart();
                // Resumen ya escalona sus tarjetas.
                if (IslandState.dashTab !== "sum")
                    Motion.stagger(item);
            }
        }
    }

    NumberAnimation {
        id: fade
        target: page.item
        property: "opacity"
        to: 1
        duration: Theme.anim.enter
        easing.type: Easing.OutCubic
    }

    Component {
        id: sumComp
        DashSummary {}
    }
    Component {
        id: mediaComp
        DashMedia {}
    }
    Component {
        id: perfComp
        DashPerf {}
    }
    Component {
        id: devComp
        DashDev {}
    }
}
