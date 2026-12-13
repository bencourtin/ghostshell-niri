// SidePanel: panel lateral izquierdo (360 px) con pestañas
//   Avisos · Apps · Clima · Chat IA
// Se abre desde los botones de la isla de apps; Panels.sideTab dice cuál.
// Chat IA: Claude y ChatGPT por sus CLI (hito 6).

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 8

    readonly property var tabs: [["info", "Avisos", true], ["apps", "Apps", true], ["clima", "Clima", true], ["chat", "Chat IA", true]]
    // Pestaña mostrada: se conserva al cerrar, para no cambiar durante la animación.
    property string tab: Panels.sideTab || "info"
    Connections {
        target: Panels
        function onSideTabChanged() {
            if (Panels.sideTab)
                root.tab = Panels.sideTab;
        }
    }

    // ---------- pestañas ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: root.tabs
            delegate: Rectangle {
                id: t
                required property var modelData
                readonly property bool on: root.tab === modelData[0]
                readonly property bool ok: modelData[2]
                Layout.fillWidth: true
                implicitHeight: Theme.size.hit
                radius: 22
                color: on ? Theme.alpha(Theme.accent, 0.2) : Theme.alpha(Theme.overlay, ma.containsMouse && ok ? 0.08 : 0)
                opacity: ok ? 1 : 0.45
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: t.modelData[1]
                    color: t.on ? Theme.accent : Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.body
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: t.ok ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (t.ok)
                        Panels.open("side:" + t.modelData[0], Panels.output)
                }
                Timer {
                    id: d
                    interval: 500
                    running: ma.containsMouse && !t.ok
                }
                Tooltip {
                    target: t
                    text: "Chat IA · llega en el hito 6"
                    shown: ma.containsMouse && !t.ok && !d.running
                }
            }
        }
        RoundIconButton {
            icon: "close"
            tooltip: "Cerrar panel"
            onClicked: Panels.close()
        }
    }

    // ---------- contenido ----------
    Loader {
        id: page
        Layout.fillWidth: true
        Layout.fillHeight: true
        sourceComponent: ({
                info: infoComp,
                apps: appsComp,
                clima: climaComp,
                chat: chatComp
            })[root.tab] ?? null
        onLoaded: {
            item.opacity = 0;
            fade.restart();
            Motion.stagger(item);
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
        id: infoComp
        NotifTab {}
    }
    Component {
        id: appsComp
        AppsTab {}
    }
    Component {
        id: climaComp
        WeatherTab {}
    }
    Component {
        id: chatComp
        ChatTab {}
    }
}
