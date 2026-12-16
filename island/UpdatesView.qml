// UpdatesView: aviso de actualizaciones (píldora junto a la isla central,
// o `> actualizaciones` en el lanzador).

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    id: root

    // Lo que no conviene interrumpir ahora mismo (se consulta al abrir).
    readonly property bool busy: Interruptions.running(["pacman", "paru", "yay", "makepkg"]).length > 0
    readonly property bool flashing: Interruptions.running(["esptool", "esptool.py", "avrdude", "openocd", "st-flash", "dfu-util", "picotool"]).length > 0
    readonly property bool gaming: GameMode.active || Interruptions.commands.some(c => /reaper SteamLaunch AppId=\d+/.test(c))
    readonly property var warnings: {
        const rows = [];
        if (Updates.nvidia)
            rows.push("Incluye el driver de NVIDIA: reinicia después.");
        else if (Updates.kernel)
            rows.push("Incluye el kernel: reinicia después.");
        if (busy)
            rows.push("Ya hay una instalación en curso.");
        if (flashing)
            rows.push("Hay un flasheo en curso: espera a que termine.");
        if (gaming)
            rows.push("Hay un juego abierto: actualiza al cerrarlo.");
        return rows;
    }

    Component.onCompleted: {
        Interruptions.scan();
        Updates.refreshIfStale();
    }
    Binding { target: Updates; property: "viewHeight"; value: body.implicitHeight + 28 }

    component Action: Rectangle {
        id: action
        property string label
        property bool primary: false
        property bool available: true
        signal clicked
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Theme.size.hit
        radius: 14
        opacity: available ? 1 : 0.45
        color: primary ? Theme.accent : Theme.alpha(Theme.overlay, area.containsMouse ? 0.08 : 0)
        border.width: primary ? 0 : 1
        border.color: Theme.alpha(Theme.overlay, 0.2)
        Text {
            anchors.centerIn: parent
            text: action.label
            color: action.primary ? Theme.accentFg : Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
            font.bold: true
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: action.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.clicked()
        }
    }

    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: {
                    if (!Updates.checked)
                        return "Buscando actualizaciones…";
                    if (Updates.count === 0)
                        return Updates.repoFailed || Updates.aurFailed ? "No se pudo comprobar" : "Todo al día";
                    return Updates.count === 1 ? "1 actualización" : Updates.count + " actualizaciones";
                }
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 14
                font.bold: true
            }
            Text {
                text: Updates.checking ? "comprobando…" : (Updates.aur.length ? Updates.aur.length + " de AUR" : "")
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
        }

        Repeater {
            model: Updates.packages.slice(0, 4)
            delegate: Rectangle {
                id: row
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 28
                radius: 10
                color: modelData.reboot ? Theme.alpha(Theme.warm, 0.14) : Theme.alpha(Theme.overlay, 0.06)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 10
                    Text {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        text: row.modelData.name
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 12
                    }
                    component Version: Text {
                        Layout.maximumWidth: row.width * 0.25
                        textFormat: Text.PlainText
                        elide: Text.ElideMiddle
                        color: Theme.muted
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                    }
                    Version { text: row.modelData.from }
                    Icon { name: "chevron-right"; size: 12; color: Theme.muted }
                    Version { text: row.modelData.to }
                }
            }
        }
        Text {
            visible: Updates.count > 4
            text: "y " + (Updates.count - 4) + " más"
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        Text {
            Layout.fillWidth: true
            visible: Updates.checked && (Updates.repoFailed || Updates.aurFailed)
            text: "No se pudo consultar " + [Updates.repoFailed ? "los repositorios" : "", Updates.aurFailed ? "AUR" : ""].filter(s => s).join(" ni ") + "."
            wrapMode: Text.Wrap
            color: Theme.danger
            font.family: Theme.font.sans
            font.pixelSize: 12
        }

        Rectangle {
            Layout.fillWidth: true
            visible: Updates.count > 0 && root.warnings.length > 0
            implicitHeight: warning.implicitHeight + 16
            radius: 14
            color: Theme.alpha(Theme.warm, 0.14)
            Text {
                id: warning
                anchors.verticalCenter: parent.verticalCenter
                x: 12
                width: parent.width - 24
                text: root.warnings.join("\n")
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 12
                lineHeight: 1.3
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Action {
                label: Updates.count ? "Después" : "Cerrar"
                onClicked: {
                    Updates.later();
                    Panels.close();
                }
            }
            Action {
                visible: Updates.count > 0
                primary: true
                available: !root.busy && !root.flashing && !Interruptions.scanning
                label: "Actualizar en terminal"
                onClicked: {
                    Updates.install();
                    Updates.later();
                    Panels.close();
                }
            }
            Action {
                visible: Updates.count === 0
                primary: true
                available: !Updates.checking
                label: "Comprobar"
                onClicked: Updates.refresh()
            }
        }
    }
}
