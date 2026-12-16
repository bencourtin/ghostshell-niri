// HistoryPanel: notificaciones pasadas, con búsqueda y filtros.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

ColumnLayout {
    id: root
    width: 352
    spacing: 8

    property string query: ""
    property bool confirming: false
    readonly property string app: History.filter.startsWith("app:") ? History.filter.slice(4) : ""
    readonly property var apps: Array.from(new Set(History.items.map(i => i.app)))
    readonly property var shown: {
        const q = query.trim().toLowerCase();
        return History.items.filter(i => (History.filter === "all" || (History.filter === "held" ? i.held : i.app === app))
            && (!q || (i.app + " " + i.summary + " " + i.body).toLowerCase().includes(q)));
    }
    Component.onDestruction: History.filter = "all"

    RowLayout {
        Text {
            Layout.fillWidth: true
            text: "Historial"
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.title
            font.weight: Font.Bold
        }
        Text {
            text: root.shown.length + " avisos"
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        RoundIconButton {
            icon: "close"
            tooltip: "Cerrar historial"
            onClicked: Panels.close()
        }
    }
    Text {
        visible: !History.enabled
        Layout.fillWidth: true
        text: "El historial está apagado (Ajustes > Notificaciones): no se guarda nada nuevo."
        wrapMode: Text.Wrap
        color: Theme.warm
        font.family: Theme.font.sans
        font.pixelSize: 12
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Theme.size.hit
        radius: 22
        color: Theme.alpha(Theme.overlay, 0.08)
        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16; color: Theme.muted }
        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 38
            anchors.rightMargin: 14
            verticalAlignment: Text.AlignVCenter
            clip: true
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
            onTextChanged: root.query = text
            Keys.onEscapePressed: Panels.close()
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Buscar avisos pasados…"
                color: Theme.muted
                font: input.font
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: [["all", "Todas"], ["held", "Retenidas"]].concat(root.apps.map(a => ["app:" + a, a]))
            delegate: Chip {
                required property var modelData
                text: modelData[1]
                on: History.filter === modelData[0]
                onClicked: History.filter = modelData[0]
            }
        }
    }
    Chip {
        visible: root.app !== ""
        readonly property bool excluded: History.excluded.includes(root.app)
        text: excluded ? "No se guarda el texto de esta app" : "Dejar de guardar su texto"
        icon: "shield"
        on: excluded
        onClicked: History.toggleExcluded(root.app)
    }
    ListView {
        Layout.fillWidth: true
        implicitHeight: 360
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: root.shown
        delegate: Rectangle {
            id: row
            required property var modelData
            width: ListView.view.width
            height: Math.max(56, texts.implicitHeight + 16)
            radius: 18
            color: Theme.alpha(Theme.overlay, 0.07)
            // El ícono original de la app; si no hay, la campana.
            IconImage {
                id: appIcon
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 30
                source: {
                    const i = row.modelData.icon;
                    if (!i)
                        return "";
                    if (i.startsWith("/"))
                        return "file://" + i;
                    if (i.includes("://"))
                        return i;
                    return Quickshell.iconPath(DesktopEntries.byId(i)?.icon ?? i, true);
                }
            }
            Icon {
                anchors.centerIn: appIcon
                visible: appIcon.status !== Image.Ready
                name: "bell"
                color: Theme.accent
            }
            Column {
                id: texts
                x: 50
                width: parent.width - 98
                anchors.verticalCenter: parent.verticalCenter
                Line { text: row.modelData.summary; font.bold: true }
                Line { text: row.modelData.body; maximumLineCount: 2 }
                Line {
                    text: row.modelData.app + " · " + Notifs.ago(row.modelData.time) + (row.modelData.held ? " · retenida en enfoque" : "")
                    color: Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 10
                }
            }
            RoundIconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                tooltip: "Descartar"
                onClicked: History.remove(row.modelData.uid)
            }
        }
        Text {
            anchors.centerIn: parent
            visible: parent.count === 0
            text: History.items.length ? "Nada con ese filtro" : "Todavía no hay avisos"
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 12
        }
    }
    Chip {
        Layout.alignment: Qt.AlignRight
        visible: History.items.length > 0
        text: root.confirming ? "Pulsa otra vez para borrar todo" : "Borrar historial"
        icon: "trash"
        on: root.confirming
        onClicked: {
            if (!root.confirming) {
                root.confirming = true;
                forget.restart();
                return;
            }
            root.confirming = false;
            History.clear();
        }
    }
    Timer {
        id: forget
        interval: 4000
        onTriggered: root.confirming = false
    }

    component Line: Text {
        width: parent.width
        visible: text !== ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        maximumLineCount: 1
        elide: Text.ElideRight
        color: Theme.text
        font.family: Theme.font.sans
        font.pixelSize: 12
    }
}
