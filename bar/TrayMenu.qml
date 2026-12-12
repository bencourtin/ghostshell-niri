// TrayMenu: menú de una app de la bandeja ("Mostrar ventana" / "Salir").
//
// Es un PopupWindow anclado al ícono, con el mismo vidrio que las islas.
// grabFocus: un clic fuera del menú (o Esc) lo cierra.
//
// "Salir" no existe en el protocolo de la bandeja (StatusNotifierItem): cada
// app lo pone en su propio menú D-Bus. Lo buscamos ahí por el texto
// ("Quit Discord", "Exit Steam", "Salir"...). Si la app no lo ofrece, el
// botón queda deshabilitado en vez de matar el proceso a ciegas.
// Clic derecho en el ícono abre el menú completo de la app.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import qs.services
import qs.components

PopupWindow {
    id: root

    property SystemTrayItem item: null
    property Item anchorItem: null
    property bool open: false

    anchor.item: anchorItem
    anchor.edges: Config.barEdge === "left" ? Edges.Right : Config.barEdge === "right" ? Edges.Left : Config.barEdge === "bottom" ? Edges.Top : Edges.Bottom
    anchor.gravity: anchor.edges
    anchor.margins.top: Config.barEdge === "top" ? 10 : 0
    anchor.margins.bottom: Config.barEdge === "bottom" ? 10 : 0
    anchor.margins.left: Config.barEdge === "left" ? 10 : 0
    anchor.margins.right: Config.barEdge === "right" ? 10 : 0

    visible: open && item !== null && anchorItem !== null
    grabFocus: true
    color: "transparent"
    implicitWidth: 210
    implicitHeight: col.implicitHeight + 12

    // Desenfoque detrás del menú, con su forma redondeada.
    BackgroundEffect.blurRegion: Region {
        item: Config.glass.blur > 0 ? card : null
        radius: 18
    }

    onVisibleChanged: if (!visible)
        open = false

    // Entradas del menú D-Bus de la app (para encontrar "Salir").
    QsMenuOpener {
        id: opener
        menu: root.item?.menu ?? null
    }
    readonly property var quitEntry: {
        const entries = opener.children?.values ?? [];
        const re = /^(quit|exit|salir|cerrar|close|terminar)\b/i;
        return entries.find(e => !e.isSeparator && re.test(e.text.replace(/&/g, "").trim())) ?? null;
    }

    readonly property string title: item ? (item.tooltipTitle || item.title || item.id) : ""
    readonly property string status: {
        if (!item)
            return "";
        if (item.status === Status.NeedsAttention)
            return "Requiere atención";
        return item.tooltipDescription ? item.tooltipDescription.replace(/<[^>]+>/g, "") : "En segundo plano";
    }

    Glass {
        id: card
        anchors.fill: parent
        radius: 18
        shadow: false
    }

    ColumnLayout {
        id: col
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 6
        }
        spacing: 4

        // Cabecera: nombre y estado.
        ColumnLayout {
            Layout.margins: 8
            Layout.fillWidth: true
            spacing: 3
            Text {
                Layout.fillWidth: true
                text: root.title
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.title
                font.weight: Font.Bold
            }
            Text {
                Layout.fillWidth: true
                text: root.status
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.small + 1
            }
        }

        MenuButton {
            text: "Mostrar ventana"
            filled: true
            onClicked: {
                root.item.activate();
                root.open = false;
            }
        }
        MenuButton {
            text: root.quitEntry ? "Salir" : "Salir (la app no lo ofrece)"
            textColor: Theme.warm
            available: root.quitEntry !== null
            onClicked: {
                root.quitEntry.triggered();
                root.open = false;
            }
        }
    }

    // Esc cierra el menú.
    Item {
        focus: true
        Keys.onEscapePressed: root.open = false
    }
}
