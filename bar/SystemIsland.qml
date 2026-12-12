// SystemIsland: isla 5 (engranaje y apagado).
//
//   engranaje  clic izquierdo = ajustes, clic derecho = centro de control
//   apagado    menú con bloquear/suspender/cerrar sesión/reiniciar/apagar
//
// Ambos se resaltan mientras su panel está abierto.

import QtQuick
import qs.services
import qs.components

Island {
    id: root

    // Monitor de esta barra: el panel se abre en el mismo.
    required property string output

    leftPadding: 3
    spacing: 6

    BarButton {
        visualSize: 40
        tooltip: "Ajustes · clic derecho: centro de control"
        background: Panels.current === "control" || Panels.current === "settings" ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.overlay, hovered ? 0.16 : 0.10)
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                Panels.toggle("control", root.output);
            else if (mouse.button === Qt.LeftButton)
                Panels.toggle("settings", root.output);
        }
        Icon {
            anchors.centerIn: parent
            name: "gear"
        }
    }

    BarButton {
        visualSize: 40
        tooltip: "Opciones de apagado"
        background: Theme.alpha(Theme.warm, Panels.current === "power" ? 0.34 : (hovered ? 0.28 : 0.2))
        onClicked: Panels.toggle("power", root.output)
        Icon {
            anchors.centerIn: parent
            name: "power"
            color: Theme.warm
            strokeWidth: 1.8
        }
    }
}
