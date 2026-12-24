import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageNet: Ajustes > Red y puertos (mockup). Datos: services/NetInfo.qml.
//
//   cabecera      IP de la LAN, latencia al router, puertos expuestos
//   Puertos       en escucha; copiar host:puerto; cerrar con dos clics
//   Conexiones    por programa (sin columna de velocidad: haría falta nethogs)
//   Dispositivos  adaptadores, interruptor de Electrónica, vecinos de la LAN

ColumnLayout {
    id: root
    spacing: 12

    Component.onCompleted: NetInfo.watching = true
    Component.onDestruction: NetInfo.watching = false

    readonly property bool electronics: Config.electronics.enabled
    readonly property var shown: NetInfo.ports.filter(p => NetInfo.filter === 0 || (NetInfo.filter === 1) === p.lan)
    property string openApp: ""

    component Mono: Text {
        color: Theme.muted
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font.mono
        font.pixelSize: 11
    }
    component Label: Text {
        color: Theme.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font.sans
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    component Line: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.alpha(Theme.overlay, 0.10)
    }
    // Botón pequeño de fila: 36 px de alto a la vista, 44 de zona de clic.
    component Ghost: Item {
        id: ghost
        property string label
        property bool available: true
        property bool alert: false
        property bool plain: false
        signal clicked
        implicitWidth: Math.max(74, caption.implicitWidth + 24)
        implicitHeight: Theme.size.hit
        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: 36
            radius: 12
            color: ghost.alert ? Theme.warm : Theme.alpha(Theme.overlay, area.containsMouse && ghost.available ? 0.08 : 0)
            border.width: ghost.alert || ghost.plain ? 0 : 1
            border.color: Theme.alpha(Theme.overlay, 0.2)
            Text {
                id: caption
                anchors.centerIn: parent
                text: ghost.label
                color: ghost.alert ? Theme.warmFg : ghost.available ? Theme.text : Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            enabled: ghost.available
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: ghost.clicked()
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
                        text: index === 0 ? NetInfo.lanIp || "sin red"
                            : index === 1 ? (NetInfo.latency < 0 ? "—" : NetInfo.latency.toFixed(NetInfo.latency < 10 ? 1 : 0).replace(".", ",") + " ms")
                            : NetInfo.ports.filter(NetInfo.announces).length + " de " + NetInfo.ports.filter(p => !NetInfo.temporary(p)).length
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 17
                        font.weight: Font.Bold
                    }
                    Text {
                        text: index === 0 ? ({ethernet: "Ethernet", wifi: "Wi-Fi"}[NetInfo.link] ?? "Red") + (NetInfo.lanIp ? " · conectado" : "")
                            : index === 1 ? "latencia al router" : "puertos expuestos a la LAN"
                        color: Theme.muted
                        font.family: Theme.font.sans
                        font.pixelSize: 12
                    }
                }
            }
        }
    }

    ChipGroup {
        Layout.fillWidth: true
        options: [[0, "Puertos"], [1, "Conexiones"], [2, "Dispositivos"]]
        current: NetInfo.tab
        onPicked: value => NetInfo.tab = value
    }

    // ---------- puertos ----------
    Section {
        visible: NetInfo.tab === 0
        RowLayout {
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: "En escucha"
                font.pixelSize: 14
            }
            ChipGroup {
                Layout.preferredWidth: 210
                spacing: 6
                options: [[0, "Todos"], [1, "LAN"], [2, "Local"]]
                current: NetInfo.filter
                onPicked: value => NetInfo.filter = value
            }
        }
        Mono {
            visible: NetInfo.message !== ""
            Layout.fillWidth: true
            text: NetInfo.message
            color: Theme.accent
        }
        Repeater {
            model: root.shown
            delegate: ColumnLayout {
                id: port
                required property var modelData
                readonly property bool ask: NetInfo.asking === modelData.key
                Layout.fillWidth: true
                spacing: 4
                Line {}
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Label {
                        Layout.preferredWidth: 52
                        text: port.modelData.port
                        font.family: Theme.font.mono
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: 1
                        Label {
                            Layout.fillWidth: true
                            text: port.modelData.name
                            font.pixelSize: 12
                        }
                        Mono {
                            Layout.fillWidth: true
                            text: port.modelData.info + (NetInfo.temporary(port.modelData) ? " · udp temporal" : "")
                            font.pixelSize: 10
                        }
                    }
                    Rectangle {
                        implicitWidth: 44
                        implicitHeight: 20
                        radius: 10
                        color: port.modelData.lan ? Theme.alpha(Theme.warm, 0.18) : Theme.alpha(Theme.overlay, 0.10)
                        Text {
                            anchors.centerIn: parent
                            text: port.modelData.lan ? "LAN" : "local"
                            color: port.modelData.lan ? Theme.warm : Theme.muted
                            font.family: Theme.font.sans
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }
                    Ghost {
                        label: NetInfo.copied === port.modelData.key ? "Copiado" : "Copiar"
                        onClicked: NetInfo.copy(port.modelData.key, port.modelData.host)
                    }
                    Ghost {
                        Layout.preferredWidth: 108
                        available: NetInfo.closable(port.modelData)
                        plain: !available
                        alert: port.ask
                        label: port.modelData.kind === "admin" ? "Requiere admin"
                            : port.modelData.kind === "protected" ? "del sistema"
                            : port.ask ? "¿Seguro?"
                            : port.modelData.kind === "own" ? "Cerrar" : "Detener"
                        onClicked: NetInfo.requestClose(port.modelData)
                    }
                }
            }
        }
        Mono {
            visible: root.shown.length === 0
            text: "nada que mostrar"
        }
    }

    // ---------- conexiones ----------
    Section {
        visible: NetInfo.tab === 1
        title: "Conexiones por app"
        Repeater {
            model: NetInfo.conns
            delegate: ColumnLayout {
                id: app
                required property var modelData
                readonly property bool open: root.openApp === modelData.name
                Layout.fillWidth: true
                spacing: 2
                Line {}
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Theme.size.hit
                    RowLayout {
                        anchors.fill: parent
                        spacing: 10
                        Icon {
                            name: app.open ? "chevron-down" : "chevron-right"
                            size: 14
                        }
                        Label {
                            Layout.fillWidth: true
                            text: app.modelData.name
                        }
                        Mono {
                            text: app.modelData.count + (app.modelData.count === 1 ? " conexión" : " conexiones")
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openApp = app.open ? "" : app.modelData.name
                    }
                }
                Repeater {
                    model: app.open ? app.modelData.hosts : []
                    delegate: Mono {
                        required property string modelData
                        Layout.leftMargin: 22
                        text: modelData
                    }
                }
            }
        }
        Mono {
            visible: NetInfo.conns.length === 0
            text: "sin conexiones abiertas"
        }
    }

    // ---------- adaptadores ----------
    Section {
        visible: NetInfo.tab === 2
        title: "Adaptadores"
        Repeater {
            model: NetInfo.adapters.filter(a => a.type === "ethernet")
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Label { text: "Ethernet" }
                    Mono {
                        Layout.fillWidth: true
                        text: modelData.info
                        font.pixelSize: 10
                    }
                }
                Ghost {
                    plain: true
                    available: false
                    label: modelData.connected ? "Conectado" : "Sin cable"
                }
            }
        }
        Repeater {
            model: [["wifi", "Wi-Fi"], ["bluetooth", "Bluetooth"]]
            delegate: RowLayout {
                id: radio
                required property var modelData
                readonly property var state: NetInfo.radios[modelData[0]]
                readonly property bool usable: state.present && state.service !== false
                Layout.fillWidth: true
                spacing: 10
                opacity: usable ? 1 : 0.45
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Label { text: radio.modelData[1] }
                    Mono {
                        text: !radio.state.present ? "sin adaptador" : !radio.usable ? "servicio apagado" : radio.state.on ? "encendido" : "apagado"
                        font.pixelSize: 10
                    }
                }
                Ghost {
                    available: radio.usable
                    label: radio.state.on ? "Activado" : "Apagado"
                    onClicked: NetInfo.setRadio(radio.modelData[0], !radio.state.on)
                }
            }
        }
    }

    // ---------- electrónica ----------
    Section {
        visible: NetInfo.tab === 2
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label {
                    text: "Electrónica"
                    font.pixelSize: 14
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: root.electronics ? "Puertos serie, placas ESP32 y avisos de placa conectada."
                        : "Apagada: no se escanean puertos serie ni se buscan placas. Actívala cuando conectes una."
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 11
                }
            }
            Ghost {
                label: root.electronics ? "Activada" : "Apagada"
                onClicked: Config.electronics.enabled = !root.electronics
            }
        }
    }

    Section {
        visible: NetInfo.tab === 2 && root.electronics
        title: "Puertos serie"
        Repeater {
            model: DevInfo.serial
            delegate: RowLayout {
                required property string modelData
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Mono {
                        text: modelData
                        color: Theme.text
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Mono {
                        text: (DevInfo.serialInfo[modelData] || "serie") + " · " + Config.dashboard.serialBaud + " baud"
                    }
                }
                Ghost {
                    label: "Monitor"
                    onClicked: DevInfo.showBoard(modelData)
                }
            }
        }
        Mono {
            visible: DevInfo.serial.length === 0
            text: "sin placas conectadas"
        }
    }

    // ---------- vecinos ----------
    Section {
        visible: NetInfo.tab === 2
        RowLayout {
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: "En tu red"
                font.pixelSize: 14
            }
            Ghost {
                available: !NetInfo.scanning
                label: NetInfo.scanning ? "Escaneando…" : NetInfo.scanned ? "Actualizado" : "Escanear"
                onClicked: NetInfo.scan()
            }
        }
        Repeater {
            // Con Electrónica apagada no se muestran las placas ESP de la red.
            model: NetInfo.neighbors.filter(n => root.electronics || !/esp32|esp8266|espressif|^esp-/i.test(n.name))
            delegate: RowLayout {
                id: near
                required property var modelData
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Label {
                        Layout.fillWidth: true
                        text: near.modelData.name
                    }
                    Mono {
                        text: near.modelData.ip + " · " + near.modelData.mac
                        font.pixelSize: 10
                    }
                }
                Ghost {
                    label: NetInfo.copied === near.modelData.ip ? "Copiado" : "Copiar IP"
                    onClicked: NetInfo.copy(near.modelData.ip, near.modelData.ip)
                }
            }
        }
        Mono {
            visible: NetInfo.neighbors.length === 0
            text: "nadie visto todavía: pulsa Escanear"
        }
    }

    // ---------- aviso ----------
    Section {
        visible: NetInfo.tab === 0
        OptionRow {
            name: "Avisar de puertos nuevos expuestos a la LAN"
            value: Config.net.portAlert ? "activado" : "apagado"
            tooltip: "Revisa los puertos cada 5 s en segundo plano y avisa en la isla, una vez por puerto"
            onClicked: Config.net.portAlert = !Config.net.portAlert
        }
    }
}
