import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// ChatTab: pestaña Chat IA del panel lateral (como el mockup).
//   Proveedores  Claude · ChatGPT (Gemini y Local atenuados: no instalados)
//   Modelo       botón "Modelo: X · via ▾" con menú
//   Mensajes     tuyos a la derecha (acento), respuestas a la izquierda
//   Entrada      Enter envía, Shift+Enter nueva línea; botón ↑ (o ■ para detener)

ColumnLayout {
    id: root
    spacing: 8

    property bool modelMenu: false

    // ---------- proveedores ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: Chat.providers
            delegate: Rectangle {
                id: pv
                required property var modelData
                readonly property bool on: Config.ai.provider === modelData.id
                readonly property bool ok: Chat.available(modelData.id)
                Layout.fillWidth: true
                implicitHeight: Theme.size.hit
                radius: 22
                opacity: ok ? 1 : 0.45
                color: on ? Theme.alpha(Theme.accent, 0.2) : Theme.alpha(Theme.overlay, pm.containsMouse && ok ? 0.08 : 0)
                Text {
                    anchors.centerIn: parent
                    text: pv.modelData.name
                    color: pv.on ? Theme.accent : Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: pm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: pv.ok ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (pv.ok) {
                        Config.ai.provider = pv.modelData.id;
                        root.modelMenu = false;
                    }
                }
                Timer {
                    id: pd
                    interval: 500
                    running: pm.containsMouse && !pv.ok
                }
                Tooltip {
                    target: pv
                    text: Chat.enabledIds.indexOf(pv.modelData.id) < 0 ? pv.modelData.name + ": no está activado (" + pv.modelData.bin + " no instalado)" : pv.modelData.bin + " no está instalado"
                    shown: pm.containsMouse && !pv.ok && !pd.running
                }
            }
        }
    }

    // ---------- modelo ----------
    Rectangle {
        id: modelBtn
        Layout.fillWidth: true
        implicitHeight: Theme.size.hit
        radius: 14
        color: Theme.alpha(Theme.overlay, mb.containsMouse ? 0.1 : 0.06)
        border.width: 1
        border.color: Theme.alpha(Theme.overlay, 0.18)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            Text {
                Layout.fillWidth: true
                text: "Modelo: " + Chat.modelLabel() + " · esfuerzo " + Chat.effortLabel()
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.body
                font.weight: Font.Medium
            }
            Text {
                text: Chat.current.via + " " + (root.modelMenu ? "▴" : "▾")
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
        }
        MouseArea {
            id: mb
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.modelMenu = !root.modelMenu
        }
    }
    // Menú de modelos y esfuerzo (desplegado en el flujo, empuja los mensajes).
    ColumnLayout {
        Layout.fillWidth: true
        visible: root.modelMenu
        spacing: 2
        Text {
            text: "Esfuerzo"
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
        ChipGroup {
            Layout.fillWidth: true
            Layout.bottomMargin: 6
            options: [["", "por defecto"]].concat(Chat.efforts.map(e => [e, Chat.effortNames[e] ?? e]))
            current: Chat.currentEffort
            onPicked: v => Chat.setEffort(v)
        }
        Text {
            text: "Modelo"
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
        Repeater {
            model: Chat.current.models
            delegate: Rectangle {
                required property var modelData
                readonly property bool on: Chat.currentModel === modelData[0]
                Layout.fillWidth: true
                implicitHeight: Theme.size.hit
                radius: 10
                color: on ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.overlay, mm.containsMouse ? 0.08 : 0.04)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 14
                    text: modelData[1]
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.body
                }
                MouseArea {
                    id: mm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Chat.setModel(modelData[0]);
                        root.modelMenu = false;
                    }
                }
            }
        }
    }

    // ---------- mensajes ----------
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 10
        model: Chat.messages
        boundsBehavior: Flickable.StopAtBounds
        // Seguir el final mientras llega la respuesta.
        onCountChanged: Qt.callLater(positionViewAtEnd)
        Connections {
            target: Chat
            function onMessagesChanged() {
                if (list.atYEnd || Chat.busy)
                    Qt.callLater(list.positionViewAtEnd);
            }
        }

        delegate: Item {
            id: msg
            required property var modelData
            required property int index
            readonly property bool mine: modelData.role === "user"
            width: list.width
            implicitHeight: bubble.height + (meta.visible ? meta.implicitHeight + 4 : 0)

            Rectangle {
                id: bubble
                anchors.right: msg.mine ? parent.right : undefined
                anchors.left: msg.mine ? undefined : parent.left
                width: Math.min(body.implicitWidth + 26, list.width * (msg.mine ? 0.85 : 0.92))
                height: body.implicitHeight + 18
                radius: 14
                color: msg.modelData.error ? Theme.alpha(Theme.danger, 0.15) : (msg.mine ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.overlay, 0.08))
                TextEdit {
                    id: body
                    x: 13
                    y: 9
                    width: parent.width - 26
                    // Mientras no llega nada: puntos animados.
                    text: msg.modelData.text || (Chat.busy && msg.index === list.count - 1 ? dots.text : "")
                    textFormat: TextEdit.MarkdownText
                    wrapMode: TextEdit.Wrap
                    readOnly: true
                    selectByMouse: true
                    color: msg.modelData.error ? Theme.danger : Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.4)
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.body
                }
            }
            Text {
                id: meta
                anchors.top: bubble.bottom
                anchors.topMargin: 4
                visible: !msg.mine && !(Chat.busy && msg.index === list.count - 1)
                text: (msg.modelData.model || "") + " · " + (msg.modelData.provider === "local" ? "en tu equipo" : "usa tu plan")
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
        }
    }
    // "…" que late mientras se espera el primer fragmento.
    Text {
        id: dots
        visible: false
        property int n: 1
        text: ".".repeat(n)
        Timer {
            running: Chat.busy
            interval: 400
            repeat: true
            onTriggered: dots.n = dots.n % 3 + 1
        }
    }

    Text {
        Layout.fillWidth: true
        visible: Chat.messages.length === 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: Chat.available(Config.ai.provider) ? "Pregunta algo. Se usa tu plan de " + Chat.current.name + ", sin herramientas." : Chat.current.bin + " no está instalado."
        color: Theme.muted
        font.family: Theme.font.sans
        font.pixelSize: 12
    }

    // ---------- entrada ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        RoundIconButton {
            icon: "reload"
            tooltip: "Nueva conversación"
            available: Chat.messages.length > 0
            onClicked: Chat.reset()
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(Theme.size.hit, input.contentHeight + 22)
            radius: 22
            color: Theme.alpha(Theme.overlay, 0.06)
            border.width: 1
            border.color: input.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
            TextEdit {
                id: input
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                focus: true
                wrapMode: TextEdit.Wrap
                color: Theme.text
                selectionColor: Theme.alpha(Theme.accent, 0.4)
                font.family: Theme.font.sans
                font.pixelSize: 14
                Component.onCompleted: forceActiveFocus()
                Keys.onPressed: event => {
                    if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                        root.submit();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        Panels.close();
                        event.accepted = true;
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: "Pregunta algo…"
                    color: Theme.muted
                    font: input.font
                }
            }
        }
        // Enviar (o detener mientras responde).
        RoundIconButton {
            icon: Chat.busy ? "stop" : "send"
            filledBg: Theme.accent
            iconColor: Theme.accentFg
            tooltip: Chat.busy ? "Detener" : "Enviar"
            available: Chat.busy || input.text.trim() !== ""
            onClicked: Chat.busy ? Chat.stop() : root.submit()
        }
    }

    function submit() {
        if (Chat.busy || input.text.trim() === "")
            return;
        Chat.send(input.text);
        input.text = "";
    }
}
