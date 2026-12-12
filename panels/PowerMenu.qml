// PowerMenu: bloquear, suspender, cerrar sesión, reiniciar, apagar.
//
// Las tres últimas piden confirmación como en el mockup: el primer clic
// cambia la fila a "¿Apagar? Clic para confirmar" (fondo "warm"); el segundo
// ejecuta. Cerrar el menú cancela la confirmación pendiente.
//
// Comandos (todos como arreglo de argumentos, sin shell):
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

    spacing: 4
    property string asking: ""   // id de la acción que espera confirmación

    // Al cerrar (o cambiar de panel) se cancela la confirmación pendiente:
    // el menú no se destruye al cerrarse, así que hay que limpiarla a mano.
    Connections {
        target: Panels
        function onCurrentChanged() {
            root.asking = "";
        }
    }

    readonly property var actions: [
        { id: "lock", name: "Bloquear", danger: false },
        { id: "sleep", name: "Suspender", danger: false },
        { id: "out", name: "Cerrar sesión", danger: true },
        { id: "reboot", name: "Reiniciar", danger: true },
        { id: "off", name: "Apagar", danger: true }
    ]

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

    Repeater {
        model: root.actions
        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool ask: root.asking === modelData.id

            Layout.preferredWidth: 250 - 12
            implicitHeight: Theme.size.hit
            radius: 12
            color: ask ? Theme.warm : Theme.alpha(Theme.overlay, area.containsMouse ? 0.14 : 0.07)
            Behavior on color {
                ColorAnimation {
                    duration: Theme.anim.fast
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                x: 12
                text: row.ask ? "¿" + row.modelData.name + "? Clic para confirmar" : row.modelData.name
                color: row.ask ? Theme.warmFg : (row.modelData.danger ? Theme.warm : Theme.text)
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.body
                font.weight: Font.Medium
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (row.modelData.danger && !row.ask)
                        root.asking = row.modelData.id;
                    else
                        root.run(row.modelData.id);
                }
            }
        }
    }
}
