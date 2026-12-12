// Vista de desarrollo del tema. Usa el mismo vidrio que la barra.
import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs.components
import Quickshell
import qs.services

FloatingWindow {
    id: win
    title: "niri-shell · vista de tema"
    implicitWidth: 1100
    implicitHeight: 700
    color: "transparent"
    BackgroundEffect.blurRegion: Region {
        item: Theme.blur > 0 ? glass : null
        radius: glass.radius
    }

    component Chip: Rectangle {
        id: chip
        property string label
        property bool on: false
        signal clicked
        implicitHeight: 44
        implicitWidth: chipText.implicitWidth + 24
        radius: 16
        color: on ? Theme.accent : Theme.alpha(Theme.overlay, chipMa.containsMouse ? 0.15 : 0.08)
        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chip.on ? Theme.accentFg : Theme.text
            font.family: Theme.font.sans
            font.pixelSize: Theme.font.body
            font.weight: Font.Medium
        }
        MouseArea {
            id: chipMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    // Fecha de muestra para la fuente CJK.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Item {
        anchors.centerIn: parent
        width: 760
        height: panel.implicitHeight + 40

        Glass {
            id: glass
            anchors.fill: parent
            radius: Theme.size.panelRadius
        }

        ColumnLayout {
            id: panel
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 16

            // Estado actual
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Tema"
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: Theme.font.large
                    font.weight: Font.Bold
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: Theme.generating ? "generando…" : (Theme.lastError !== "" ? "error: " + Theme.lastError : Theme.colors.mode + " · " + Theme.colors.scheme + " · contraste " + Theme.colors.contrast)
                    color: Theme.lastError !== "" ? Theme.danger : Theme.muted
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                }
            }

            // Modo
            RowLayout {
                spacing: 8
                Chip { label: "Claro"; on: Config.theme.mode === "light"; onClicked: Config.theme.mode = "light" }
                Chip { label: "Oscuro"; on: Config.theme.mode === "dark"; onClicked: Config.theme.mode = "dark" }
                Item { implicitWidth: 16 }
                Chip { label: "Contraste −"; onClicked: Config.theme.contrast = Math.max(-1, Math.round((Config.theme.contrast - 0.25) * 100) / 100) }
                Chip { label: "Contraste +"; onClicked: Config.theme.contrast = Math.min(1, Math.round((Config.theme.contrast + 0.25) * 100) / 100) }
            }

            // Esquemas
            Flow {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: Theme.schemes
                    delegate: Chip {
                        required property string modelData
                        label: modelData
                        on: Config.theme.scheme === modelData
                        onClicked: Config.theme.scheme = modelData
                    }
                }
            }

            // Paleta
            GridLayout {
                Layout.fillWidth: true
                columns: 6
                columnSpacing: 8
                rowSpacing: 8
                Repeater {
                    model: [["Primario", "primary", "primaryFg"], ["Cont. primario", "primaryContainer", "primaryContainerFg"], ["Secundario", "secondary", "secondaryFg"], ["Terciario", "tertiary", "tertiaryFg"], ["Error", "danger", "dangerFg"], ["Superficie", "surface", "surfaceFg"], ["Cont. bajo", "surfaceLow", "surfaceFg"], ["Contenedor", "surfaceContainer", "surfaceFg"], ["Cont. alto", "surfaceHigh", "surfaceFg"], ["Cont. máx.", "surfaceHighest", "surfaceFg"], ["Contorno", "outline", "surface"], ["Inverso", "inverseSurface", "inverseSurfaceFg"]]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 54
                        radius: 12
                        color: Theme.colors[modelData[1]]
                        border.width: 1
                        border.color: Theme.alpha(Theme.outlineVariant, 0.6)
                        Column {
                            anchors {
                                left: parent.left
                                bottom: parent.bottom
                                margins: 8
                            }
                            Text { text: modelData[0]; color: Theme.colors[modelData[2]]; font.family: Theme.font.sans; font.pixelSize: Theme.font.small; font.weight: Font.Medium }
                            Text { text: Theme.colors[modelData[1]]; color: Theme.colors[modelData[2]]; font.family: Theme.font.mono; font.pixelSize: 10; opacity: 0.8 }
                        }
                    }
                }
            }

            // Fuentes
            ColumnLayout {
                spacing: 4
                Text { text: "Space Grotesk · Barra e isla dinámica"; color: Theme.text; font.family: Theme.font.sans; font.pixelSize: 22; font.weight: Font.Medium }
                Text { text: "JetBrains Mono · 0123456789"; color: Theme.muted; font.family: Theme.font.mono; font.pixelSize: Theme.font.body }
                Text { text: "Noto Sans CJK · " + Qt.locale("zh_CN").toString(clock.date, "M月d日 dddd"); color: Theme.muted; font.family: Theme.font.cjk; font.pixelSize: Theme.font.body }
            }
        }
    }
}
