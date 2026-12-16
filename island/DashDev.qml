// DashDev: pestaña Dev.
//
//   repo        rama, cambios y commits por subir; abrir editor o terminal
//               (clic en el nombre: siguiente repo de Config.dashboard.repos)
//   firmware    sin proyecto configurado: deshabilitado
//   servicios   Config.dashboard.services; detener pide un segundo clic
//   placa       puerto serie conectado; clic = copiar la ruta
//   Claude Code sesión en curso; clic = ir a su terminal

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

ColumnLayout {
    id: root
    spacing: 8

    // Consultar git y servicios solo mientras esta pestaña existe.
    Component.onCompleted: DevInfo.watching = true
    Component.onDestruction: DevInfo.watching = false

    property int repoIndex: 0
    readonly property var repo: DevInfo.repos[repoIndex % Math.max(1, DevInfo.repos.length)] ?? null

    component Pill: Rectangle {
        id: pill
        property string label
        property bool available: true
        signal clicked
        implicitHeight: Theme.size.hit
        implicitWidth: pillText.implicitWidth + 28
        radius: 22
        opacity: available ? 1 : 0.45
        color: Theme.alpha(Theme.overlay, area.containsMouse ? 0.08 : 0)
        border.width: 1
        border.color: Theme.alpha(Theme.overlay, 0.2)
        Text {
            id: pillText
            anchors.centerIn: parent
            text: pill.label
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            enabled: pill.available
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }
    component Mono: Text {
        color: Theme.muted
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font.mono
        font.pixelSize: 11
    }
    component Title: Text {
        color: Theme.text
        textFormat: Text.PlainText
        font.family: Theme.font.sans
        font.pixelSize: 12
        font.weight: Font.Bold
    }

    // ---------- repo ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: 74
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 8
            spacing: 8
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 4
                    RowLayout {
                        width: parent.width
                        spacing: 8
                        Title {
                            text: root.repo?.name ?? "sin repos"
                            font.pixelSize: 14
                        }
                        Icon {
                            visible: root.repo?.ok ?? false
                            name: "git-branch"
                            size: 14
                            color: Theme.accent
                        }
                        Mono {
                            Layout.fillWidth: true
                            text: root.repo?.ok ? root.repo.branch : ""
                            color: Theme.accent
                        }
                    }
                    Mono {
                        width: parent.width
                        textFormat: Text.StyledText
                        text: {
                            const r = root.repo;
                            if (!r)
                                return "";
                            if (!r.ok)
                                return "no es un repo";
                            const files = r.changes === 0 ? "limpio" : r.changes + (r.changes === 1 ? " archivo" : " archivos");
                            const lines = r.added || r.removed ? " · <font color='#0f7a63'>+" + r.added + "</font> <font color='#b4552d'>−" + r.removed + "</font>" : "";
                            return files + lines + (r.ahead ? " · " + r.ahead + " por subir" : "");
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: DevInfo.repos.length > 1
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.repoIndex++
                }
            }
            Pill {
                label: "Editor"
                available: root.repo !== null
                onClicked: {
                    Quickshell.execDetached([Config.dashboard.editor, root.repo.path]);
                    IslandState.closeDash();
                }
            }
            Pill {
                label: "Terminal"
                available: root.repo !== null
                onClicked: {
                    Quickshell.execDetached(["alacritty", "--working-directory", root.repo.path]);
                    IslandState.closeDash();
                }
            }
        }
    }

    // ---------- firmware (sin proyecto) ----------
    Card {
        Layout.fillWidth: true
        implicitHeight: 62
        opacity: 0.45
        Column {
            anchors.verticalCenter: parent.verticalCenter
            x: 14
            width: parent.width - 28
            spacing: 6
            Mono {
                text: "Firmware · sin proyecto configurado"
                color: Theme.text
            }
            Row {
                width: parent.width
                spacing: 4
                Repeater {
                    model: ["compilar", "enlazar", "flashear", "verificar"]
                    delegate: Column {
                        required property string modelData
                        width: (parent.width - 12) / 4
                        spacing: 3
                        Rectangle {
                            width: parent.width
                            height: 6
                            radius: 3
                            color: Theme.alpha(Theme.overlay, 0.14)
                        }
                        Mono {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: parent.modelData
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 8

        // ---------- servicios ----------
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 115
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 0
                Repeater {
                    model: DevInfo.services.slice(0, 3)
                    delegate: Item {
                        id: service
                        required property var modelData
                        property bool asking: false
                        Layout.fillWidth: true
                        implicitHeight: Theme.size.hit
                        opacity: modelData.installed ? 1 : 0.45
                        Timer {
                            running: service.asking
                            interval: 4000
                            onTriggered: service.asking = false
                        }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8
                            Rectangle {
                                implicitWidth: 8
                                implicitHeight: 8
                                radius: 4
                                color: service.modelData.active ? "#0f7a63" : Theme.alpha(Theme.muted, 0.4)
                            }
                            Mono {
                                Layout.fillWidth: true
                                color: service.asking ? Theme.warm : Theme.text
                                text: service.asking ? "¿Detener " + service.modelData.unit + "?"
                                    : service.modelData.unit + (service.modelData.installed ? (service.modelData.user ? "" : " · sistema") : " · no instalado")
                            }
                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 18
                                radius: 9
                                color: service.modelData.active ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
                                Rectangle {
                                    y: 2
                                    x: service.modelData.active ? 16 : 2
                                    width: 14
                                    height: 14
                                    radius: 7
                                    color: Theme.surface
                                    Behavior on x { NumberAnimation { duration: Theme.anim.fast } }
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: service.modelData.installed
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                // Encender es directo; detener pide confirmar.
                                if (service.modelData.active && !service.asking) {
                                    service.asking = true;
                                    return;
                                }
                                service.asking = false;
                                DevInfo.toggleService(service.modelData);
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 100
            spacing: 8

            // ---------- placa ----------
            Card {
                id: board
                visible: Config.electronics.enabled
                readonly property string dev: DevInfo.serial[0] ?? ""
                Layout.fillWidth: true
                Layout.fillHeight: true
                opacity: dev ? 1 : 0.45
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 12
                    width: parent.width - 24
                    spacing: 3
                    Title { text: board.dev ? "Placa conectada" : "Sin placa" }
                    Mono {
                        width: parent.width
                        text: board.dev ? board.dev : "conecta una por USB"
                        font.pixelSize: 10
                    }
                    Mono {
                        width: parent.width
                        visible: board.dev !== ""
                        text: DevInfo.serialInfo[board.dev] || "serie"
                        color: Theme.text
                        font.pixelSize: 10
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: board.dev !== ""
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: DevInfo.showBoard(board.dev)
                }
            }

            // ---------- Claude Code ----------
            Card {
                id: claude
                readonly property string sid: ClaudeCode.request?.sid ?? ClaudeCode.working[0] ?? Object.keys(ClaudeCode.sessions)[0] ?? ""
                readonly property var session: ClaudeCode.sessions[sid] ?? null
                readonly property string status: ClaudeCode.request ? "espera tu permiso" : !session ? "sin sesiones" : session.state === "working" ? "trabajando" : "terminó"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 12
                    width: parent.width - 24
                    spacing: 3
                    Title { text: "Claude Code" }
                    Mono {
                        width: parent.width
                        text: claude.session?.project ?? "—"
                        font.pixelSize: 10
                    }
                    Row {
                        spacing: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 8
                            height: 8
                            radius: 4
                            color: ClaudeCode.request || claude.session?.state === "working" ? Theme.warm : Theme.alpha(Theme.muted, 0.4)
                        }
                        Mono {
                            text: claude.status
                            color: Theme.text
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: claude.session !== null
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        ClaudeCode.focusTerminal(claude.sid);
                        IslandState.closeDash();
                    }
                }
            }
        }
    }
}
