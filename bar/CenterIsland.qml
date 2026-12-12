// CenterIsland: isla 3, la "isla dinámica" del centro.
//
// En el hito 2 tiene dos estados, como el reposo del mockup:
//   * algo suena (MPRIS)  -> carátula + título + ecualizador animado (360 px)
//   * nada suena          -> hora + fecha en mandarín, "M月d日 dddd" (280 px)
//
// Al cambiar de estado, el ancho anima con rebote y el contenido nuevo entra
// con un fundido corto (la animación ".in" del mockup).
// El clic (abrir el dashboard) y los demás estados (volumen, aviso, pipeline,
// serial) llegan en el hito 4.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.services
import qs.components

Item {
    id: root

    readonly property MprisPlayer player: Media.active
    readonly property bool playing: player !== null

    implicitHeight: Theme.size.bar
    implicitWidth: playing ? 360 : 280

    property bool _ready: false
    Component.onCompleted: Qt.callLater(() => _ready = true)
    Behavior on implicitWidth {
        enabled: root._ready
        NumberAnimation {
            duration: 420 * Theme.anim.scale
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.2, 1.25, 0.3, 1, 1, 1]
        }
    }

    Glass {
        anchors.fill: parent
        radius: Theme.size.islandRadius
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Recorte con la forma de la isla: el contenido no se sale mientras anima.
    ClippingRectangle {
        anchors.fill: parent
        radius: Theme.size.islandRadius
        color: "transparent"

        Loader {
            id: view
            anchors.fill: parent
            sourceComponent: root.playing ? nowPlaying : clockView
            // Entrada: de transparente, 4 px más arriba y al 97 %, a normal.
            onLoaded: enter.restart()
        }
    }

    ParallelAnimation {
        id: enter
        NumberAnimation {
            target: view.item
            property: "opacity"
            from: 0
            to: 1
            duration: Theme.anim.enter
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: view.item
            property: "y"
            from: -4
            to: 0
            duration: Theme.anim.enter
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: view.item
            property: "scale"
            from: 0.97
            to: 1
            duration: Theme.anim.enter
            easing.type: Easing.OutCubic
        }
    }

    // ---------- reposo: hora + fecha en mandarín ----------
    Component {
        id: clockView
        Item {
            width: parent?.width ?? 0
            height: parent?.height ?? 0
            RowLayout {
                anchors.centerIn: parent
                spacing: 14
                Text {
                    text: Qt.formatTime(clock.date, "HH:mm")
                    color: Theme.text
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.body
                    font.weight: Font.Bold
                }
                Text {
                    text: Qt.locale("zh_CN").toString(clock.date, "M月d日 dddd")
                    color: Theme.muted
                    font.family: Theme.font.cjk
                    font.pixelSize: Theme.font.body
                }
            }
        }
    }

    // ---------- reproduciendo ----------
    Component {
        id: nowPlaying
        Item {
            width: parent?.width ?? 0
            height: parent?.height ?? 0

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 16
                spacing: 12

                // Carátula de 28 px con esquinas de 8; si no hay, un degradado.
                ClippingRectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 8
                    color: "transparent"
                    // Fondo por si no hay carátula (ClippingRectangle no admite gradient).
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Theme.warm }
                            GradientStop { position: 1; color: Theme.accent }
                        }
                    }
                    Image {
                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(56, 56)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        const p = root.player;
                        if (!p)
                            return "";
                        return p.trackTitle || p.identity;
                    }
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.body
                    font.weight: Font.Bold
                }

                // Ecualizador decorativo: 5 barras que suben y bajan.
                Row {
                    Layout.preferredHeight: 18
                    height: 18
                    spacing: 2
                    Repeater {
                        model: [10, 16, 12, 18, 9]
                        delegate: Rectangle {
                            required property int modelData
                            required property int index
                            // Row solo coloca en x; la y la fijamos para alinear abajo.
                            y: 18 - modelData
                            width: 3
                            height: modelData
                            radius: 1.5
                            color: Theme.warm
                            transformOrigin: Item.Bottom
                            SequentialAnimation on scale {
                                loops: Animation.Infinite
                                running: Theme.anim.scale > 0
                                NumberAnimation { from: 0.3; to: 1; duration: 450 + index * 90; easing.type: Easing.InOutSine }
                                NumberAnimation { from: 1; to: 0.3; duration: 450 + index * 90; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }
            }
        }
    }
}
