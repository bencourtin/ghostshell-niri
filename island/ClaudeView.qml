// ClaudeView: Claude Code en la isla (mockup "cc").
//
//   perm  pide permiso: comando completo, Ver en terminal / Rechazar / Permitir
//   work  últimas acciones
//   done  terminó: resumen, Descartar / Ir a la terminal
//   wait  pregunta algo que solo se responde en la terminal
//
// "Permitir" se habilita 600 ms después de aparecer el pedido (para que un clic
// que iba a otra cosa no apruebe) y, si el comando no cabe, al llegar al final.

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

Item {
    id: root

    readonly property string phase: ClaudeCode.view
    readonly property var req: ClaudeCode.request
    readonly property var session: ClaudeCode.session
    property bool armed: false
    property bool reviewed: false

    function elapsed(ms: real): string {
        const s = Math.max(0, Math.floor(ms / 1000));
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0");
    }
    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    // Cada pedido nuevo vuelve a armar el botón y a exigir verlo entero.
    readonly property int reqKey: req?.key ?? 0
    onReqKeyChanged: restart()
    Component.onCompleted: restart()
    function restart() {
        armed = false;
        reviewed = false;
        arm.restart();
        scroller.contentY = 0;
    }
    Timer {
        id: arm
        interval: 600
        onTriggered: {
            root.armed = true;
            root.checkReviewed();
        }
    }
    function checkReviewed() {
        if (armed && scroller.contentHeight <= scroller.contentY + scroller.height + 2)
            reviewed = true;
    }

    Binding {
        target: ClaudeCode
        property: "viewHeight"
        value: Math.ceil(column.implicitHeight) + 28
        when: root.phase !== ""
        restoreMode: Binding.RestoreNone
    }

    component Action: Rectangle {
        id: action
        property string label
        property string icon
        property bool primary: false
        property bool available: true
        signal clicked
        implicitHeight: Theme.size.hit
        implicitWidth: icon ? Theme.size.hit : actionText.implicitWidth + (primary ? 40 : 28)
        radius: 14
        color: primary ? Theme.accent : Theme.alpha(Theme.overlay, area.containsMouse ? 0.1 : 0)
        border.width: primary ? 0 : 1
        border.color: Theme.alpha(Theme.overlay, 0.2)
        opacity: available ? 1 : 0.45
        Icon {
            anchors.centerIn: parent
            visible: action.icon !== ""
            name: action.icon
            size: 16
        }
        Text {
            id: actionText
            anchors.centerIn: parent
            text: action.label
            color: action.primary ? Theme.accentFg : Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            enabled: action.available
            cursorShape: Qt.PointingHandCursor
            onClicked: action.clicked()
        }
    }

    component Small: Text {
        color: Theme.muted
        textFormat: Text.PlainText
        font.family: Theme.font.mono
        font.pixelSize: 11
    }

    ColumnLayout {
        id: column
        x: 16
        y: 14
        width: parent.width - 32
        spacing: 10

        RowLayout {
            spacing: 8
            Rectangle {
                implicitWidth: 10
                implicitHeight: 10
                radius: 5
                color: root.phase === "done" ? Theme.accent : Theme.warm
            }
            Text {
                text: "Claude Code"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Small {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.session?.project ?? ""
                font.pixelSize: 12
            }
            Small {
                text: root.phase === "perm" ? "espera tu permiso"
                    : root.phase === "wait" ? "te pregunta algo"
                    : !root.session ? ""
                    : root.phase === "done" ? "terminó · " + root.elapsed(root.session.ended - root.session.since)
                    : "trabajando · " + root.elapsed(clock.date.getTime() - root.session.since)
            }
            Action {
                visible: root.phase === "work"
                icon: "close"
                onClicked: ClaudeCode.dismiss()
            }
        }

        // ---------- permiso ----------
        RowLayout {
            visible: root.phase === "perm"
            Small {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: "Quiere usar " + (root.req?.tool ?? "") + (root.req?.about ? " · " + root.req.about : "")
                font.pixelSize: 12
            }
            Small {
                visible: ClaudeCode.pending.length > 1
                text: "+" + (ClaudeCode.pending.length - 1) + " en cola"
            }
        }
        Rectangle {
            visible: root.phase === "perm"
            Layout.fillWidth: true
            implicitHeight: scroller.height + 20
            radius: 12
            color: Theme.alpha(Theme.overlay, 0.08)
            Flickable {
                id: scroller
                x: 12
                y: 10
                width: parent.width - 24
                height: Math.min(contentHeight, 180)
                contentHeight: command.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                onContentYChanged: root.checkReviewed()
                Text {
                    id: command
                    width: scroller.width
                    text: root.req?.detail ?? ""
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    color: Theme.text
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
            }
        }
        Small {
            visible: root.phase === "perm" && !root.reviewed && scroller.contentHeight > scroller.height + 2
            text: "Desliza hasta el final para poder permitir"
            color: Theme.warm
        }
        RowLayout {
            visible: root.phase === "perm"
            spacing: 8
            Action {
                label: "Ver en terminal"
                onClicked: {
                    const req = root.req;
                    ClaudeCode.focusTerminal(req.sid);
                    ClaudeCode.reply(req, "");
                }
            }
            Item { Layout.fillWidth: true }
            Action {
                label: "Rechazar"
                onClicked: ClaudeCode.reply(root.req, "deny")
            }
            Action {
                label: "Permitir"
                primary: true
                available: root.armed && root.reviewed
                onClicked: ClaudeCode.reply(root.req, "allow")
            }
        }

        // ---------- trabajando ----------
        Column {
            visible: root.phase === "work"
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: root.session?.steps ?? []
                delegate: Row {
                    id: step
                    required property var modelData
                    width: parent.width
                    spacing: 6
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: step.modelData.done ? "check" : "chevron-right"
                        size: 13
                        color: step.modelData.done ? Theme.muted : Theme.text
                    }
                    Small {
                        width: parent.width - 19
                        elide: Text.ElideRight
                        text: step.modelData.text
                        color: step.modelData.done ? Theme.muted : Theme.text
                        font.pixelSize: 12
                    }
                }
            }
            Small {
                visible: (root.session?.steps.length ?? 0) === 0
                text: "pensando…"
                font.pixelSize: 12
            }
        }

        // ---------- terminó / pregunta ----------
        Text {
            visible: root.phase === "done" || root.phase === "wait"
            Layout.fillWidth: true
            text: root.phase === "wait" ? "Responde en la terminal." : (root.session?.last || "Listo.")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
        }
        RowLayout {
            visible: root.phase === "done" || root.phase === "wait"
            spacing: 8
            Item { Layout.fillWidth: true }
            Action {
                label: "Descartar"
                onClicked: ClaudeCode.dismiss()
            }
            Action {
                label: "Ir a la terminal"
                primary: true
                onClicked: {
                    ClaudeCode.focusTerminal(ClaudeCode.peekId);
                    ClaudeCode.dismiss();
                }
            }
        }
    }
}
