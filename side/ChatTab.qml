import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// ChatTab: pestaña Chat IA del panel lateral (diseño B "Cápsula").
//
//   mensajes   tuyos a la derecha (acento), respuestas a la izquierda
//   cápsula    texto arriba; abajo el botón "modelo · esfuerzo", nueva
//              conversación y enviar (o detener)
//   desplegable proveedor, modelo y barras de esfuerzo en escalera
//
// Enter envía, Shift+Enter nueva línea, Esc cierra el desplegable o el panel.

Item {
    id: root

    property bool modelMenu: false
    readonly property color tint: Chat.current.color
    readonly property string modelShort: Chat.currentModel === "" ? Chat.current.name : Chat.modelLabel()

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // ---------- mensajes ----------
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 10
            model: Chat.messages
            boundsBehavior: Flickable.StopAtBounds
            TapHandler {
                enabled: root.modelMenu
                onTapped: root.modelMenu = false
            }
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

        // ---------- cápsula ----------
        Rectangle {
            id: composer
            Layout.fillWidth: true
            implicitHeight: box.implicitHeight + 12
            radius: 24
            color: Theme.alpha(Theme.overlay, 0.07)
            border.width: 1
            border.color: input.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.16)

            ColumnLayout {
                id: box
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    leftMargin: 14
                    rightMargin: 6
                    topMargin: 6
                }
                spacing: 4

                // Archivo adjunto desde la bandeja: clic para quitarlo.
                Rectangle {
                    visible: FileTray.attached !== null
                    Layout.maximumWidth: box.width
                    implicitWidth: chipText.implicitWidth + 24
                    implicitHeight: Theme.size.hit
                    radius: 14
                    color: Theme.alpha(FileTray.attached?.kind === "none" ? Theme.danger : Theme.accent, 0.16)
                    Row {
                        id: chipText
                        anchors.centerIn: parent
                        spacing: 6
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "file"
                            size: 14
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, box.width - 64)
                            elide: Text.ElideMiddle
                            textFormat: Text.PlainText
                            text: (FileTray.attached?.name ?? "") + (FileTray.attached?.reason ? " · " + FileTray.attached.reason : "")
                            color: Theme.text
                            font.family: Theme.font.mono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "close"
                            size: 14
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: FileTray.detach()
                    }
                }

                Flickable {
                    id: scroll
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(120, Math.max(36, input.contentHeight + 14))
                    contentHeight: input.contentHeight + 14
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    TextEdit {
                        id: input
                        y: 7
                        width: scroll.width
                        focus: true
                        wrapMode: TextEdit.Wrap
                        color: Theme.text
                        selectionColor: Theme.alpha(Theme.accent, 0.4)
                        font.family: Theme.font.sans
                        font.pixelSize: 14
                        Component.onCompleted: forceActiveFocus()
                        onCursorRectangleChanged: {
                            const bottom = cursorRectangle.y + cursorRectangle.height + 14;
                            if (bottom > scroll.contentY + scroll.height)
                                scroll.contentY = bottom - scroll.height;
                            else if (cursorRectangle.y < scroll.contentY)
                                scroll.contentY = cursorRectangle.y;
                        }
                        Keys.onPressed: event => {
                            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                                root.submit();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Escape) {
                                if (root.modelMenu)
                                    root.modelMenu = false;
                                else
                                    Panels.close();
                                event.accepted = true;
                            }
                        }
                        Text {
                            visible: input.text === ""
                            text: "Pregunta algo…"
                            color: Theme.muted
                            font: input.font
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    // Botón "modelo · esfuerzo".
                    Rectangle {
                        Layout.leftMargin: -8
                        Layout.maximumWidth: 230
                        implicitWidth: chip.implicitWidth + 28
                        implicitHeight: Theme.size.hit
                        radius: 22
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.alpha(Theme.overlay, 0.22)
                        RowLayout {
                            id: chip
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 8
                            Rectangle {
                                implicitWidth: 10
                                implicitHeight: 10
                                radius: 5
                                color: root.tint
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.modelShort + " · " + (Chat.currentEffort ? (Chat.effortNames[Chat.currentEffort] ?? Chat.currentEffort) : "auto")
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Icon {
                                name: root.modelMenu ? "chevron-up" : "chevron-down"
                                size: 14
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.modelMenu = !root.modelMenu
                        }
                    }
                    Item { Layout.fillWidth: true }
                    RoundIconButton {
                        icon: "restart"
                        tooltip: "Nueva conversación"
                        available: Chat.messages.length > 0
                        onClicked: Chat.reset()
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
            }
        }
    }

    // ---------- desplegable ----------
    Rectangle {
        visible: root.modelMenu
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: composer.height + 6
        height: menu.implicitHeight + 16
        radius: 22
        color: Theme.surface
        border.width: 1
        border.color: Theme.alpha(Theme.overlay, 0.18)
        // Se traga los clics: no deben llegar a los mensajes.
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: menu
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 6

            RowLayout {
                spacing: 4
                Repeater {
                    model: Chat.providers
                    delegate: Rectangle {
                        id: pv
                        required property var modelData
                        readonly property bool on: Config.ai.provider === modelData.id
                        readonly property bool ok: Chat.available(modelData.id)
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 40
                        radius: 14
                        opacity: ok ? 1 : 0.45
                        color: on ? modelData.color : "transparent"
                        border.width: 1
                        border.color: on ? modelData.color : Theme.alpha(Theme.overlay, 0.16)
                        Text {
                            anchors.centerIn: parent
                            text: pv.modelData.name
                            color: pv.on ? "white" : Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: pm
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: pv.ok ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: if (pv.ok)
                                Config.ai.provider = pv.modelData.id
                        }
                        Timer {
                            id: pd
                            interval: 500
                            running: pm.containsMouse && !pv.ok
                        }
                        Tooltip {
                            target: pv
                            text: pv.modelData.bin + " no está instalado"
                            shown: pm.containsMouse && !pv.ok && !pd.running
                        }
                    }
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(200, contentHeight)
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: Chat.current.models
                delegate: Rectangle {
                    id: entry
                    required property var modelData
                    readonly property bool on: Chat.currentModel === modelData[0]
                    width: ListView.view.width
                    height: Theme.size.hit
                    radius: 14
                    color: Theme.alpha(Theme.accent, on ? 0.14 : (mm.containsMouse ? 0.08 : 0))
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        Rectangle {
                            implicitWidth: 9
                            implicitHeight: 9
                            radius: 5
                            color: entry.on ? root.tint : Theme.alpha(Theme.muted, 0.3)
                        }
                        Column {
                            Layout.fillWidth: true
                            Text {
                                width: parent.width
                                text: entry.modelData[1]
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }
                            Text {
                                width: parent.width
                                text: entry.modelData[2] ?? ""
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Theme.muted
                                font.family: Theme.font.sans
                                font.pixelSize: 11
                            }
                        }
                        Icon {
                            opacity: entry.on ? 1 : 0
                            name: "check"
                            size: 16
                            color: Theme.accent
                        }
                    }
                    MouseArea {
                        id: mm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Chat.setModel(entry.modelData[0])
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.alpha(Theme.overlay, 0.14)
            }
            RowLayout {
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                Text {
                    Layout.fillWidth: true
                    text: "Esfuerzo"
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
                Text {
                    text: Chat.currentEffort ? (Chat.effortNames[Chat.currentEffort] ?? Chat.currentEffort) + " · " + (Chat.effortHints[Chat.currentEffort] ?? "") : "por defecto"
                    color: Theme.accent
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
            // Escalera: se llenan hasta el elegido; otro clic vuelve a "por defecto".
            RowLayout {
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 4
                Repeater {
                    model: Chat.efforts
                    delegate: Item {
                        id: step
                        required property string modelData
                        required property int index
                        readonly property int chosen: Chat.efforts.indexOf(Chat.currentEffort)
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: Theme.size.hit
                        Column {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            spacing: 4
                            Rectangle {
                                width: parent.width
                                height: 6 + step.index * 3
                                radius: 5
                                color: step.index <= step.chosen ? root.tint : Theme.alpha(Theme.overlay, 0.14)
                            }
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: Chat.effortNames[step.modelData] ?? step.modelData
                                color: Theme.text
                                opacity: step.index === step.chosen ? 1 : 0.7
                                font.family: Theme.font.sans
                                font.pixelSize: 11
                                font.weight: step.index === step.chosen ? Font.Bold : Font.Normal
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Chat.setEffort(step.index === step.chosen ? "" : step.modelData)
                        }
                    }
                }
            }
        }
    }

    function submit() {
        if (Chat.busy || input.text.trim() === "")
            return;
        Chat.send(input.text);
        input.text = "";
    }
}
