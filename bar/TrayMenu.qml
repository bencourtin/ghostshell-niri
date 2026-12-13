// TrayMenu: menú completo de una app de la bandeja, con el estilo del shell.
//
// Es un PopupWindow anclado al ícono, con el mismo vidrio que las islas.
// Cabecera con nombre y estado, y debajo las entradas que entrega la app
// (TrayMenuEntries). Si no caben, se desplaza.
// grabFocus: un clic fuera del menú (o Esc) lo cierra.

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
    implicitWidth: 264
    implicitHeight: Math.min(720, col.implicitHeight + 12)

    // Desenfoque detrás del menú, con su forma redondeada.
    BackgroundEffect.blurRegion: Region {
        item: Theme.blurOn ? card : null
        radius: 18
    }

    onVisibleChanged: if (!visible)
        open = false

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

    Flickable {
        anchors.fill: parent
        anchors.margins: 6
        contentHeight: col.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: col
            width: parent.width
            spacing: 0

            // Cabecera: nombre y estado.
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.topMargin: 6
                Layout.bottomMargin: 8
                spacing: 10
                Text {
                    Layout.fillWidth: true
                    text: root.title
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.body
                    font.weight: Font.Bold
                }
                Text {
                    Layout.maximumWidth: 130
                    text: root.status
                    elide: Text.ElideRight
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.small
                }
            }

            // Se recrea al cambiar de app: los submenús empiezan plegados.
            Loader {
                Layout.fillWidth: true
                active: root.visible
                sourceComponent: TrayMenuEntries {
                    menu: root.item?.menu ?? null
                    onDone: root.open = false
                }
            }
        }
    }

    // Esc cierra el menú.
    Item {
        focus: true
        Keys.onEscapePressed: root.open = false
    }
}
