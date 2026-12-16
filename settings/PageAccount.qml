import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Bluetooth
import qs.services
import qs.components

// PageAccount: Cuenta, la página de entrada de Ajustes.
//   Cabecera   banner (fondo actual), avatar, usuario@equipo, sistema, red
//   Izquierda  Idioma · Bluetooth · Atajos
//   Derecha    Nube · Personalización (fondos + accesos a Tema y Fondo)

ColumnLayout {
    id: root
    spacing: 12

    signal go(string section)

    // ---------- cabecera ----------
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 220
        radius: 20
        color: Theme.alpha(Theme.overlay, 0.07)
        clip: true

        ClippingRectangle {
            width: parent.width
            height: 140
            topLeftRadius: 20
            topRightRadius: 20
            color: Theme.surface2
            Image {
                anchors.fill: parent
                source: Session.banner ? "file://" + Session.banner : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 1400
            }
        }
        Avatar {
            x: 20
            y: 96
            size: 88
            borderWidth: 3
            borderColor: Theme.surface2
        }
        ColumnLayout {
            x: 124
            y: 148
            width: parent.width - 140
            spacing: 4
            Text {
                text: Session.user + "@" + Session.host
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 18
                font.weight: Font.Bold
            }
            Text {
                text: "Linux · " + Session.wmVersion + " · activo hace " + SysStats.upText()
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            Row {
                spacing: 5
                Icon {
                    name: Network.kind === "wired" ? "ethernet" : (Network.kind === "wifi" ? "wifi" : "wifi-off")
                    size: 13
                    color: Theme.muted
                }
                Text {
                    text: Network.kind === "wired" ? "Red cableada" : (Network.kind === "wifi" ? Network.name : "Sin conexión")
                    color: Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: 11
                }
            }
        }
    }

    // ---------- dos columnas ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            spacing: 12

            Section {
                title: "Idioma"
                OptionRow {
                    name: "Idioma de la interfaz"
                    value: "Español"
                    available: false
                    tooltip: "Por ahora el shell solo está en español"
                }
            }
            Section {
                id: btSec
                title: "Bluetooth"
                readonly property var bt: Bluetooth.defaultAdapter
                OptionRow {
                    name: "Bluetooth"
                    value: btSec.bt ? (btSec.bt.enabled ? "activado" : "desactivado") : "sin adaptador"
                    available: btSec.bt !== null
                    tooltip: btSec.bt ? "" : "No hay adaptador o el servicio bluetooth está apagado"
                    onClicked: btSec.bt.enabled = !btSec.bt.enabled
                }
                Repeater {
                    model: (Bluetooth.defaultAdapter?.devices?.values ?? []).filter(d => d.paired)
                    delegate: OptionRow {
                        required property var modelData
                        name: modelData.name || modelData.address
                        value: modelData.connected ? "conectado" : "conectar"
                        onClicked: modelData.connected = !modelData.connected
                    }
                }
            }
            Section {
                title: "Atajos"
                OptionRow {
                    name: "Configurar atajos"
                    valueIcon: "chevron-right"
                    available: false
                    tooltip: "Los atajos viven en ~/.config/niri/config.kdl: editarlos desde aquí requiere tu aprobación"
                }
                OptionRow {
                    name: "Mapa de atajos"
                    value: "abrir"
                    tooltip: "También: > atajos en el lanzador"
                    onClicked: Panels.open("keys", Panels.output)
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            spacing: 12

            Section {
                title: "Nube"
                OptionRow {
                    name: "Google Drive (rclone)"
                    value: "no configurado"
                    available: false
                    tooltip: "rclone no está instalado"
                }
                OptionRow {
                    name: "Respaldo de la configuración"
                    value: "desactivado"
                    available: false
                    tooltip: "Necesita rclone configurado"
                }
            }
            Section {
                title: "Personalización"
                WallpaperGrid {
                    Layout.fillWidth: true
                    limit: 6
                    thumbHeight: 58
                }
                OptionRow {
                    name: "Modo de color"
                    value: Theme.light ? "claro" : "oscuro"
                    onClicked: Config.theme.mode = Theme.light ? "dark" : "light"
                }
                OptionRow {
                    name: "Tema y matugen"
                    valueIcon: "chevron-right"
                    onClicked: root.go("theme")
                }
                OptionRow {
                    name: "Fondo de pantalla"
                    valueIcon: "chevron-right"
                    onClicked: root.go("wall")
                }
            }
        }
    }
}
