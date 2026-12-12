// ThemePreview: ventana de desarrollo para revisar el tema del hito 1.
//
// No es parte del shell final. Muestra, sobre el wallpaper real:
//   * una barra de muestra con islas de vidrio (sin desenfoque todavía:
//     el desenfoque lo pone niri, y eso llega en el hito 2);
//   * la paleta generada por matugen;
//   * las tres fuentes (Space Grotesk, mono, CJK);
//   * controles que cambian Config y disparan matugen de verdad.
//
// Abrir/cerrar: qs ipc -p ~/proyectos/niri-shell call dev preview

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.services

FloatingWindow {
    id: win
    title: "niri-shell · vista de tema"
    implicitWidth: 1100
    implicitHeight: 700
    color: "black"

    // ---------- fondo: el wallpaper real ----------
    Image {
        anchors.fill: parent
        source: Config.theme.source === "wallpaper" ? "file://" + Config.theme.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // Con color manual no hay imagen: un degradado del acento hace de fondo.
        Rectangle {
            anchors.fill: parent
            visible: parent.source == ""
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.mix(Theme.accent, "black", 0.5) }
                GradientStop { position: 1; color: Theme.mix(Theme.warm, "black", 0.4) }
            }
        }
    }

    // ---------- componente: isla de vidrio ----------
    // Rectángulo con el color de vidrio, borde fino y sombra (la ".g" del mockup).
    component Island: Item {
        id: island
        default property alias content: row.data
        property int padding: 10
        implicitWidth: row.implicitWidth + padding * 2
        implicitHeight: Theme.size.bar

        RectangularShadow {
            anchors.fill: bg
            radius: bg.radius
            offset.y: Theme.shadowOffset
            blur: Theme.shadowBlur
            color: Theme.shadow
        }
        Rectangle {
            id: bg
            anchors.fill: parent
            radius: Theme.size.islandRadius
            color: Theme.glass
            border.width: 1
            border.color: Theme.glassBorder
            Behavior on color { ColorAnimation { duration: Theme.anim.normal } }
        }
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 4
        }
    }

    // Botón redondo de 34 px con hover (capa "overlay" al 10/15 %).
    component RoundButton: Rectangle {
        id: btn
        property string glyph
        property bool active: false
        signal clicked
        implicitWidth: Theme.size.button
        implicitHeight: Theme.size.button
        radius: width / 2
        color: active ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.overlay, ma.containsMouse ? 0.15 : 0.10)
        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
        Text {
            anchors.centerIn: parent
            text: btn.glyph
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: Theme.size.icon
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    // Chip de texto (esquemas, modo).
    component Chip: Rectangle {
        id: chip
        property string label
        property bool on: false
        signal clicked
        implicitHeight: 32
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

    // Reloj para la isla central.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // =====================================================================
    // Barra de muestra
    // =====================================================================
    RowLayout {
        id: bar
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: Theme.size.margin
        }
        spacing: Theme.size.gap

        // 1. Ventanas: un punto por ventana, la activa alargada.
        Island {
            Repeater {
                model: 4
                delegate: Rectangle {
                    required property int index
                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: 3
                    Layout.rightMargin: 3
                    implicitWidth: index === 1 ? 22 : 8
                    implicitHeight: 8
                    radius: 4
                    color: index === 1 ? Theme.accent : Theme.alpha(Theme.text, 0.45)
                }
            }
        }

        // 2. Apps: avisos, apps, clima, IA.
        Island {
            padding: 5
            RoundButton { glyph: "󰂚" }
            RoundButton { glyph: "󰀻" }
            Rectangle {
                implicitHeight: Theme.size.button
                implicitWidth: weatherRow.implicitWidth + 24
                radius: height / 2
                color: Theme.alpha(Theme.accent, 0.18)
                RowLayout {
                    id: weatherRow
                    anchors.centerIn: parent
                    spacing: 7
                    Text { text: "󰖗"; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: Theme.size.icon }
                    Text { text: "18°"; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: Theme.font.body; font.weight: Font.DemiBold }
                }
            }
            RoundButton { glyph: "󰚩" }
        }

        Item { Layout.fillWidth: true }

        // 3. Isla central: hora + fecha en mandarín.
        Island {
            padding: 18
            Text {
                text: Qt.formatTime(clock.date, "HH:mm")
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.title
                font.weight: Font.Bold
            }
            Text {
                Layout.leftMargin: 6
                text: Qt.locale("zh_CN").toString(clock.date, "M月d日 dddd")
                color: Theme.muted
                font.family: Theme.font.cjk
                font.pixelSize: Theme.font.body
            }
        }

        Item { Layout.fillWidth: true }

        // 4. Bandeja: temperatura, red, volumen.
        Island {
            padding: 14
            Text { text: "54°C"; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: Theme.font.small; font.weight: Font.DemiBold }
            Text { Layout.leftMargin: 8; text: "󰈀"; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: Theme.size.icon }
            Text { Layout.leftMargin: 8; text: "󰕾"; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: Theme.size.icon }
        }

        // 5. Sistema: engranaje y apagado.
        Island {
            padding: 5
            RoundButton { glyph: "󰒓" }
            RoundButton { glyph: "󰐥" }
        }
    }

    // =====================================================================
    // Panel de vidrio con paleta, fuentes y controles
    // =====================================================================
    Item {
        anchors {
            top: bar.bottom
            topMargin: 24
            horizontalCenter: parent.horizontalCenter
        }
        width: 760
        height: panel.implicitHeight + 40

        RectangularShadow {
            anchors.fill: panelBg
            radius: panelBg.radius
            offset.y: Theme.shadowOffset
            blur: Theme.shadowBlur
            color: Theme.shadow
        }
        Rectangle {
            id: panelBg
            anchors.fill: parent
            radius: Theme.size.panelRadius
            color: Theme.glass
            border.width: 1
            border.color: Theme.glassBorder
            Behavior on color { ColorAnimation { duration: Theme.anim.normal } }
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
                Text { text: "JetBrains Mono · 54°C  192.168.1.20  12.4 GB  󰍛 󰈀 󰕾"; color: Theme.muted; font.family: Theme.font.mono; font.pixelSize: Theme.font.body }
                Text { text: "Noto Sans CJK · " + Qt.locale("zh_CN").toString(clock.date, "M月d日 dddd"); color: Theme.muted; font.family: Theme.font.cjk; font.pixelSize: Theme.font.body }
            }
        }
    }
}
