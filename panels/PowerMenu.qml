// PowerMenu: bloquear, suspender, cerrar sesión, reiniciar, apagar.
//
// Dos vistas, como el mockup:
//   lista         cuadrícula 3 + 2. Bloquear y suspender se ejecutan al clic.
//   confirmación  cerrar sesión, reiniciar y apagar abren una segunda vista que
//                 lista lo que se interrumpiría (services/Interruptions.qml).
//
// Contra el doble clic: el botón que ejecuta queda deshabilitado hasta que
// termina la revisión y pasan 600 ms desde que se abrió la confirmación.
// No hay atajo de Intro. Esc o un clic fuera cierran y cancelan.
//
// Comandos (todos como arreglo de argumentos):
//   Bloquear       qs -c lock -n           (el bloqueo del rice, Super+Alt+L)
//   Suspender      bloquear y, 1 s después, systemctl suspend
//                  (al despertar la sesión ya está bloqueada)
//   Cerrar sesión  niri msg action quit --skip-confirmation
//   Reiniciar      systemctl reboot
//   Apagar         systemctl poweroff

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 8
    width: 276

    property string asking: ""   // "" = lista; si no, "out" | "reboot" | "off"
    property bool armed: false

    readonly property var confirmations: ({
            out: {question: "¿Cerrar la sesión?", verb: "Cerrar sesión"},
            reboot: {question: "¿Reiniciar el equipo?", verb: "Reiniciar"},
            off: {question: "¿Apagar el equipo?", verb: "Apagar"}
        })

    function ask(id: string) {
        armed = false;
        asking = id;
        Interruptions.scan();
        arm.restart();
        Motion.stagger(root);
    }
    Timer {
        id: arm
        interval: 600
        onTriggered: root.armed = true
    }

    // El menú no se destruye al cerrarse: hay que volver a la lista a mano.
    Connections {
        target: Panels
        function onCurrentChanged() {
            root.asking = "";
            if (Panels.current === "power") {
                SysStats.refreshUptime();
                Motion.stagger(root);
            }
        }
    }
    Component.onCompleted: {
        SysStats.refreshUptime();
        Motion.stagger(root);
    }

    function run(id: string) {
        Panels.close();
        switch (id) {
        case "lock":
            Quickshell.execDetached(["qs", "-c", "lock", "-n"]);
            break;
        case "sleep":
            Quickshell.execDetached(["qs", "-c", "lock", "-n"]);
            // Un Timer aquí no sirve: el menú se destruye al cerrarse.
            // El comando es fijo (no recibe datos de fuera): `sh -c` es seguro.
            Quickshell.execDetached(["sh", "-c", "sleep 1 && systemctl suspend"]);
            break;
        case "out":
            Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
            break;
        case "reboot":
            Quickshell.execDetached(["systemctl", "reboot"]);
            break;
        case "off":
            Quickshell.execDetached(["systemctl", "poweroff"]);
            break;
        }
    }

    // Botón grande de la lista: ícono arriba, nombre abajo.
    component Action: Rectangle {
        id: action
        required property string icon
        required property string label
        property bool accent: false
        signal clicked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 72
        radius: 16
        color: accent ? Theme.alpha(Theme.warm, mouse.containsMouse ? 0.22 : 0.14)
                      : Theme.alpha(Theme.overlay, mouse.containsMouse ? 0.14 : 0.07)
        border.width: accent ? 1.5 : 0
        border.color: Theme.alpha(Theme.warm, 0.55)
        scale: mouse.pressed ? 0.94 : 1

        Column {
            anchors.centerIn: parent
            spacing: 6
            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: action.icon
                size: action.implicitHeight > 72 ? 26 : 20
                color: action.accent ? Theme.warm : Theme.text
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: action.label
                color: action.accent ? Theme.warm : Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.clicked()
        }
    }

    // ---------- cabecera ----------
    RowLayout {
        spacing: 10
        Avatar {
            size: 36
        }
        Column {
            Layout.fillWidth: true
            Text {
                text: Session.user + "@" + Session.host
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Text {
                text: "encendido " + SysStats.upText()
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
        }
    }

    // ---------- lista ----------
    ColumnLayout {
        visible: root.asking === ""
        spacing: 8
        RowLayout {
            spacing: 8
            Action {
                icon: "lock"
                label: "Bloquear"
                onClicked: root.run("lock")
            }
            Action {
                icon: "moon"
                label: "Suspender"
                onClicked: root.run("sleep")
            }
            Action {
                icon: "logout"
                label: "Cerrar sesión"
                onClicked: root.ask("out")
            }
        }
        RowLayout {
            spacing: 8
            Action {
                icon: "restart"
                label: "Reiniciar"
                implicitHeight: 84
                onClicked: root.ask("reboot")
            }
            Action {
                icon: "power"
                label: "Apagar"
                implicitHeight: 84
                accent: true
                onClicked: root.ask("off")
            }
        }
        // Del mockup, sin implementar: se muestra deshabilitado.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.size.hit
            radius: 14
            color: Theme.alpha(Theme.overlay, 0.06)
            opacity: 0.45
            Text {
                anchors.verticalCenter: parent.verticalCenter
                x: 12
                text: "Apagar al terminar la descarga · pendiente"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
            }
        }
    }

    // ---------- confirmación ----------
    ColumnLayout {
        visible: root.asking !== ""
        spacing: 10

        Text {
            text: root.confirmations[root.asking]?.question ?? ""
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 15
            font.weight: Font.Bold
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: lines.implicitHeight + 20
            radius: 14
            color: Theme.alpha(Theme.warm, 0.14)
            Column {
                id: lines
                readonly property var rows: root.asking === "" || Interruptions.scanning ? [] : Interruptions.list(root.asking)
                x: 12
                y: 10
                width: parent.width - 24
                spacing: 3
                Text {
                    text: Interruptions.scanning ? "Revisando…" : (lines.rows.length ? "Se interrumpirá:" : "No detecté nada en curso.")
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
                Repeater {
                    model: lines.rows
                    delegate: Text {
                        required property var modelData
                        width: lines.width
                        text: "· " + modelData.text
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                        font.weight: modelData.critical ? Font.Bold : Font.Normal
                    }
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: "Guarda tu trabajo: los cambios sin guardar no se detectan."
            wrapMode: Text.Wrap
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
        RowLayout {
            spacing: 8
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.size.hit
                radius: 14
                color: Theme.alpha(Theme.overlay, cancel.containsMouse ? 0.12 : 0)
                border.width: 1
                border.color: Theme.alpha(Theme.overlay, 0.2)
                Text {
                    anchors.centerIn: parent
                    text: "Cancelar"
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: cancel
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.asking = ""
                }
            }
            Rectangle {
                readonly property bool ready: root.armed && !Interruptions.scanning
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.size.hit
                radius: 14
                color: Theme.warm
                opacity: ready ? 1 : 0.45
                Text {
                    anchors.centerIn: parent
                    text: root.confirmations[root.asking]?.verb ?? ""
                    color: Theme.warmFg
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: parent.ready
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.run(root.asking)
                }
            }
        }
    }
}
