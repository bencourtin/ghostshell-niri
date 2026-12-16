import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageEnv: entornos (servicios) y procesos.
//   Perfiles   services/Profiles.qml
//   Entornos   Config.dashboard.services; detener pide un segundo clic
//   Procesos   los 8 que más usan CPU o RAM, con "Terminar" y confirmación

ColumnLayout {
    id: root
    spacing: 12

    Component.onCompleted: {
        DevInfo.watching = true;
        Processes.watching = true;
    }
    Component.onDestruction: {
        DevInfo.watching = false;
        DevInfo.wantContainers = false;
        Processes.watching = false;
    }

    function mem(mb: real): string {
        return mb >= 1000 ? (mb / 1024).toFixed(1).replace(".", ",") + " GB" : Math.round(mb) + " MB";
    }
    readonly property var installed: DevInfo.services.filter(s => s.installed)
    readonly property var labels: ({docker: "Docker", ollama: "Ollama", postgresql: "PostgreSQL", jupyter: "Jupyter", "wt-netwatch": "wt-netwatch"})

    component Mono: Text {
        color: Theme.muted
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font.mono
        font.pixelSize: 11
    }

    Section {
        title: "Perfiles"
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: Profiles.list
                delegate: Rectangle {
                    id: profile
                    required property var modelData
                    readonly property bool on: Profiles.current === modelData.id
                    readonly property bool ask: Profiles.asking === modelData.id
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 76
                    radius: 16
                    color: ask ? Theme.warm : on ? Theme.accent : Theme.alpha(Theme.overlay, pick.containsMouse ? 0.08 : 0)
                    border.width: 1
                    border.color: ask ? Theme.warm : on ? Theme.accent : Theme.alpha(Theme.overlay, 0.16)
                    readonly property color ink: ask ? Theme.warmFg : on ? Theme.accentFg : Theme.text
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        width: parent.width - 24
                        spacing: 4
                        Text {
                            text: profile.ask ? "¿" + profile.modelData.name + "?" : profile.modelData.name
                            color: profile.ink
                            font.family: Theme.font.sans
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            text: profile.modelData.desc
                            wrapMode: Text.Wrap
                            color: profile.ink
                            font.family: Theme.font.sans
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        id: pick
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Profiles.request(profile.modelData.id)
                    }
                }
            }
        }
        Mono {
            visible: Profiles.note !== ""
            Layout.fillWidth: true
            text: Profiles.note
        }
    }

    // ---------- cifras ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: 3
            delegate: Rectangle {
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 62
                radius: 18
                color: Theme.alpha(Theme.accent, 0.14)
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 14
                    Text {
                        text: index === 0 ? root.installed.filter(s => s.active).length + " de " + root.installed.length
                            : index === 1 ? Processes.rows.length
                            : root.mem(Processes.rows.reduce((t, p) => t + p.ram, 0))
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 20
                        font.weight: Font.Bold
                    }
                    Text {
                        text: ["entornos activos", "procesos destacados", "RAM que ocupan"][index]
                        color: Theme.muted
                        font.family: Theme.font.sans
                        font.pixelSize: 12
                    }
                }
            }
        }
    }

    // ---------- entornos ----------
    Section {
        title: "Entornos"
        Repeater {
            model: DevInfo.services
            delegate: ColumnLayout {
                id: env
                required property var modelData
                readonly property bool expandable: modelData.unit === "docker" && modelData.active
                property bool open: false
                property bool asking: false
                Layout.fillWidth: true
                spacing: 2
                opacity: modelData.installed ? 1 : 0.45
                onOpenChanged: DevInfo.wantContainers = open

                Timer {
                    running: env.asking
                    interval: 4000
                    onTriggered: env.asking = false
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Rectangle {
                        implicitWidth: 9
                        implicitHeight: 9
                        radius: 5
                        color: env.modelData.active ? "#0f7a63" : Theme.alpha(Theme.muted, 0.4)
                    }
                    Text {
                        Layout.preferredWidth: 96
                        text: root.labels[env.modelData.unit] ?? env.modelData.unit
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                    Mono {
                        Layout.fillWidth: true
                        color: env.asking ? Theme.warm : Theme.muted
                        text: env.asking ? "¿Detener? Pulsa el interruptor otra vez"
                            : !env.modelData.installed ? "no instalado"
                            : !env.modelData.active ? "detenido"
                            : env.modelData.user ? "servicio de usuario" : "servicio del sistema"
                    }
                    Mono {
                        Layout.preferredWidth: 64
                        horizontalAlignment: Text.AlignRight
                        color: Theme.text
                        text: env.modelData.active && env.modelData.memory > 0 ? root.mem(env.modelData.memory / 1048576) : "—"
                    }
                    Item {
                        visible: env.expandable
                        implicitWidth: Theme.size.hit
                        implicitHeight: Theme.size.hit
                        Icon {
                            anchors.centerIn: parent
                            name: env.open ? "chevron-down" : "chevron-right"
                            size: 16
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: env.open = !env.open
                        }
                    }
                    Item {
                        implicitWidth: 52
                        implicitHeight: Theme.size.hit
                        Rectangle {
                            anchors.centerIn: parent
                            width: 36
                            height: 20
                            radius: 10
                            color: env.modelData.active ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
                            Rectangle {
                                y: 2
                                x: env.modelData.active ? 18 : 2
                                width: 16
                                height: 16
                                radius: 8
                                color: Theme.surface
                                Behavior on x { NumberAnimation { duration: Theme.anim.fast } }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: env.modelData.installed
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (env.modelData.active && !env.asking) {
                                    env.asking = true;
                                    return;
                                }
                                env.asking = false;
                                DevInfo.toggleService(env.modelData);
                            }
                        }
                    }
                }
                Repeater {
                    model: env.open && env.expandable ? DevInfo.containers : []
                    delegate: RowLayout {
                        required property var modelData
                        Layout.leftMargin: 32
                        Layout.fillWidth: true
                        Mono {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Theme.text
                        }
                        Mono { text: modelData.memory }
                    }
                }
                Mono {
                    Layout.leftMargin: 32
                    visible: env.open && env.expandable && DevInfo.containers.length === 0
                    text: "sin contenedores en marcha"
                }
            }
        }
    }

    // ---------- procesos ----------
    Section {
        title: "Procesos"
        ChipGroup {
            Layout.fillWidth: true
            options: [["cpu", "CPU"], ["ram", "RAM"]]
            current: Processes.sortBy
            onPicked: value => Processes.sortBy = value
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Mono { Layout.fillWidth: true; text: "nombre"; font.pixelSize: 10 }
            Mono { Layout.preferredWidth: 56; text: "PID"; font.pixelSize: 10 }
            Mono { Layout.preferredWidth: 48; horizontalAlignment: Text.AlignRight; text: "CPU"; font.pixelSize: 10 }
            Mono { Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight; text: "RAM"; font.pixelSize: 10 }
            Item { implicitWidth: 96; implicitHeight: 1 }
        }
        Repeater {
            model: Processes.rows.length
            delegate: RowLayout {
                id: proc
                required property int index
                readonly property var row: Processes.rows[index] ?? ({pid: 0, name: "", cpu: 0, ram: 0})
                readonly property bool locked: Processes.isProtected(row)
                readonly property bool ask: Processes.asking === row.pid
                Layout.fillWidth: true
                spacing: 10
                Mono { Layout.fillWidth: true; text: proc.row.name; color: Theme.text }
                Mono { Layout.preferredWidth: 56; text: proc.row.pid }
                Mono { Layout.preferredWidth: 48; horizontalAlignment: Text.AlignRight; color: Theme.text; text: Math.round(proc.row.cpu) + "%" }
                Mono { Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight; color: Theme.text; text: root.mem(proc.row.ram) }
                Item {
                    implicitWidth: 96
                    implicitHeight: Theme.size.hit
                    Rectangle {
                        anchors.centerIn: parent
                        width: 96
                        height: 36
                        radius: 12
                        color: proc.ask ? Theme.warm : "transparent"
                        border.width: proc.locked || proc.ask ? 0 : 1
                        border.color: Theme.alpha(Theme.overlay, 0.2)
                        Text {
                            anchors.centerIn: parent
                            text: proc.locked ? "del sistema" : (proc.ask ? "¿Seguro?" : "Terminar")
                            color: proc.locked ? Theme.muted : (proc.ask ? Theme.warmFg : Theme.text)
                            font.family: Theme.font.sans
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !proc.locked
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: Processes.terminate(proc.row)
                    }
                }
            }
        }
    }
}
