// SystemIsland: isla 5 (engranaje y apagado).
//
//   engranaje: clic = ajustes (hito 5), clic derecho = centro de control (hito 3)
//   apagado:   menú con bloquear/suspender/cerrar sesión/reiniciar/apagar (hito 3)
//
// En el hito 2 ambos están deshabilitados a la vista; el tooltip lo explica.

import QtQuick
import qs.services
import qs.components

Island {
    leftPadding: 3
    spacing: 6

    BarButton {
        visualSize: 40
        available: false
        tooltip: "Ajustes (hito 5) · clic derecho: centro de control (hito 3)"
        Icon {
            anchors.centerIn: parent
            name: "gear"
        }
    }

    BarButton {
        visualSize: 40
        available: false
        tooltip: "Apagado · llega en el hito 3"
        background: Theme.alpha(Theme.warm, 0.2)
        Icon {
            anchors.centerIn: parent
            name: "power"
            color: Theme.warm
            strokeWidth: 1.8
        }
    }
}
