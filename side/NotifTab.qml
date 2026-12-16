// NotifTab: pestaña Avisos del panel lateral.
//
//   Perfil       banner (el wallpaper), avatar, usuario@equipo, tiempo encendido
//   Barra        No molestar (sí/no) · Limpiar todo
//   Grupos       uno por app: ícono, nombre, hace cuánto, contador ▾/▴.
//                Plegado muestra 2 avisos en una línea; desplegado, todos.
//                Clic en un aviso = su acción por defecto (y se descarta).
//                Clic derecho en un grupo = descartar el grupo.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 8

    // Grupos desplegados (por nombre de app).
    property var open: []

    Component.onCompleted: {
        Notifs.markRead();
        SysStats.refreshUptime();
    }

    // Reloj para refrescar los "hace X min" cada minuto.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ---------- perfil ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: 250
        radius: 20
        clip: true

        ClippingRectangle {
            width: parent.width
            height: 160
            topLeftRadius: 20
            topRightRadius: 20
            color: Theme.surface2
            Image {
                anchors.fill: parent
                source: Session.banner !== "" ? "file://" + Session.banner : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 720
            }
        }
        Avatar {
            x: 16
            y: 122
            size: 76
            borderWidth: 3
            borderColor: Theme.surface2
        }
        Text {
            x: 104
            y: 172
            width: parent.width - 116
            text: Session.user + "@" + Session.host
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 16
            font.weight: Font.Bold
        }
        Text {
            x: 104
            y: 200
            text: "Linux · activo hace " + SysStats.upText()
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
    }

    // ---------- No molestar / Limpiar ----------
    RowLayout {
        Layout.fillWidth: true
        Rectangle {
            implicitHeight: Theme.size.hit
            implicitWidth: dndText.implicitWidth + 28
            radius: 22
            color: Notifs.dnd ? Theme.alpha(Theme.warm, 0.22) : Theme.alpha(Theme.overlay, dndMa.containsMouse ? 0.08 : 0)
            border.width: 1
            border.color: Notifs.dnd ? Theme.warm : Theme.alpha(Theme.overlay, 0.18)
            Behavior on color {
                ColorAnimation {
                    duration: Theme.anim.fast
                }
            }
            Text {
                id: dndText
                anchors.centerIn: parent
                text: "No molestar: " + (GameMode.active ? "modo juego" : (Notifs.dnd ? "sí" : "no"))
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.body
                font.weight: Font.Medium
            }
            MouseArea {
                id: dndMa
                anchors.fill: parent
                hoverEnabled: true
                enabled: !GameMode.active
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: Notifs.toggleDnd()
            }
        }
        Item {
            Layout.fillWidth: true
        }
        Chip {
            text: "Historial"
            icon: "clock"
            onClicked: Panels.open("history", Panels.output)
        }
        Rectangle {
            implicitHeight: Theme.size.hit
            implicitWidth: clearText.implicitWidth + 28
            radius: 22
            color: Theme.alpha(Theme.overlay, clearMa.containsMouse ? 0.08 : 0)
            opacity: Notifs.list.length > 0 ? 1 : 0.45
            Text {
                id: clearText
                anchors.centerIn: parent
                text: "Limpiar todo"
                color: Theme.accent
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.body
                font.weight: Font.Medium
            }
            MouseArea {
                id: clearMa
                anchors.fill: parent
                hoverEnabled: true
                enabled: Notifs.list.length > 0
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: Notifs.clear()
            }
        }
    }

    // ---------- grupos ----------
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 8
        model: Notifs.groups
        boundsBehavior: Flickable.StopAtBounds

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 12
            visible: Notifs.list.length === 0
            text: "Sin avisos pendientes"
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.body
        }

        // Animaciones al entrar/salir grupos.
        add: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.anim.normal
            }
        }
        displaced: Transition {
            NumberAnimation {
                property: "y"
                duration: Theme.anim.normal
                easing.type: Easing.OutCubic
            }
        }

        delegate: Card {
            id: g
            required property var modelData
            readonly property bool expanded: root.open.includes(modelData.app)
            width: list.width
            implicitHeight: row.implicitHeight + 20

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: Notifs.dismissGroup(g.modelData.app)
            }

            RowLayout {
                id: row
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    leftMargin: 10
                    rightMargin: 8
                    topMargin: 10
                }
                spacing: 10

                // Ícono de la app, o su inicial sobre el acento.
                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: 36
                    implicitHeight: 36
                    radius: 18
                    color: icon.status === Image.Ready ? Theme.alpha(Theme.overlay, 0.08) : Theme.accent
                    IconImage {
                        id: icon
                        anchors.centerIn: parent
                        implicitSize: 22
                        source: {
                            const i = g.modelData.icon;
                            if (!i)
                                return "";
                            return i.startsWith("/") ? "file://" + i : (i.includes("://") ? i : Quickshell.iconPath(i, true));
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: icon.status !== Image.Ready
                        text: g.modelData.app.charAt(0).toUpperCase()
                        color: Theme.accentFg
                        font.family: Theme.font.sans
                        font.pixelSize: 15
                        font.weight: Font.Bold
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: g.modelData.app
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: Theme.font.body
                            font.weight: Font.Bold
                        }
                        Text {
                            text: {
                                clock.date; // refrescar cada minuto
                                return Notifs.ago(g.modelData.latest);
                            }
                            color: Theme.muted
                            font.family: Theme.font.mono
                            font.pixelSize: 11
                        }
                        // Contador + plegar/desplegar (zona de 52×44).
                        Item {
                            implicitWidth: 52
                            implicitHeight: Theme.size.hit
                            Row {
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: g.modelData.items.length
                                    color: Theme.text
                                    font.family: Theme.font.mono
                                    font.pixelSize: 12
                                }
                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: g.expanded ? "chevron-up" : "chevron-down"
                                    size: 14
                                }
                            }
                            MouseArea {
                                anchors.centerIn: parent
                                width: 52
                                height: 44
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const name = g.modelData.app;
                                    root.open = g.expanded ? root.open.filter(app => app !== name) : root.open.concat([name]);
                                }
                            }
                        }
                    }
                    Repeater {
                        model: g.expanded ? g.modelData.items : g.modelData.items.slice(0, 2)
                        delegate: Text {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.minimumHeight: Theme.size.hit
                            verticalAlignment: Text.AlignVCenter
                            textFormat: Text.StyledText
                            // Título en negrita + cuerpo atenuado, como el mockup.
                            text: "<b>" + esc(modelData.summary) + "</b> <font color='" + Theme.muted + "'>" + esc(modelData.body) + "</font>"
                            wrapMode: g.expanded ? Text.Wrap : Text.NoWrap
                            elide: g.expanded ? Text.ElideNone : Text.ElideRight
                            maximumLineCount: g.expanded ? 6 : 1
                            lineHeight: 1.15
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: 12
                            function esc(s) {
                                return (s || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Notifs.activate(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
