import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.components

// LauncherPreview: detalle de la fila elegida y sus acciones. Cuando una acción
// pide confirmación, la pregunta ocupa este panel.
//
// Las listas tienen huecos fijos que se rellenan u ocultan: esto se redibuja en
// cada tecla, y crear los elementos de nuevo cada vez costaba varios ms.

Item {
    id: root
    property bool live: false
    readonly property var row: Launcher.row
    readonly property var p: Launcher.preview ?? ({})
    readonly property bool asking: Launcher.asking !== null

    // Verde/ámbar/rojo no siguen a Matugen: son avisos (60 % y 85 %).
    function tone(v: real): color {
        return v > 85 ? "#fb7185" : v > 60 ? "#fbbf24" : Theme.accent;
    }

    component Action: Rectangle {
        id: act
        property string label
        property string hint
        property bool main: false
        property bool danger: false
        signal clicked
        Layout.fillWidth: true
        implicitHeight: Theme.size.hit
        radius: 22
        color: main ? (danger ? Theme.danger : Theme.accent) : Theme.alpha(Theme.accent, area.containsMouse ? 0.22 : 0.12)
        scale: area.pressed ? 0.97 : 1
        Accessible.role: Accessible.Button
        Accessible.name: label
        readonly property color ink: main ? (danger ? Theme.dangerFg : Theme.accentFg) : Theme.text
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            Text {
                Layout.fillWidth: true
                text: act.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: act.ink
                font.family: Theme.font.sans
                font.pixelSize: act.main ? 13 : 12
                font.weight: act.main ? Font.Bold : Font.Medium
            }
            Text {
                text: act.hint
                color: act.ink
                opacity: 0.75
                font.family: Theme.font.mono
                font.pixelSize: 10
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: act.clicked()
        }
    }

    // ---------- confirmación ----------
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        visible: root.asking
        spacing: 12
        Icon { name: "warning"; size: 40; color: Theme.danger }
        Text {
            Layout.fillWidth: true
            text: Launcher.asking?.ask.title ?? ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 18
            font.bold: true
        }
        // El comando completo, con scroll si es largo.
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumHeight: ask.implicitHeight + 24
            radius: 14
            color: Theme.alpha(Theme.overlay, 0.08)
            Flickable {
                anchors.fill: parent
                anchors.margins: 12
                clip: true
                contentHeight: ask.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                Text {
                    id: ask
                    width: parent.width
                    text: Launcher.asking?.ask.body ?? ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: Theme.text
                    font.family: Theme.font.mono
                    font.pixelSize: 11
                }
            }
        }
        Item { Layout.fillHeight: true }
        Action { label: Launcher.asking?.ask.ok ?? ""; hint: "Enter"; main: true; danger: Launcher.asking?.ask.danger ?? false; onClicked: Launcher.confirm() }
        Action { label: "Cancelar"; hint: "Esc"; onClicked: Launcher.asking = null }
    }

    // ---------- detalle ----------
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        visible: !root.asking && root.row !== null
        spacing: 11

        Rectangle {
            id: box
            readonly property bool image: !!root.p.image
            readonly property string big: root.p.big ?? ""
            Layout.preferredWidth: image ? -1 : Math.min(330, Math.max(92, bigText.visible ? bigText.implicitWidth + 36 : 0))
            Layout.fillWidth: image
            // Con tres barras y texto (procesos) hace falta el sitio.
            Layout.preferredHeight: image ? 130 : root.p.bars?.length > 2 ? 72 : 92
            radius: image ? 14 : 26
            clip: true
            color: root.p.swatch ? root.p.swatch : root.p.icon || root.p.letter ? "transparent" : Theme.alpha(Theme.accent, 0.16)
            transform: Translate { id: bob }
            // Flota despacio.
            SequentialAnimation {
                running: root.live && root.visible && !box.image && !root.asking
                loops: Animation.Infinite
                onRunningChanged: if (!running) bob.y = 0
                NumberAnimation { target: bob; property: "y"; from: 0; to: -4; duration: 2100; easing.type: Easing.InOutSine }
                NumberAnimation { target: bob; property: "y"; from: -4; to: 0; duration: 2100; easing.type: Easing.InOutSine }
            }
            IconImage {
                anchors.fill: parent
                visible: !!root.p.icon
                asynchronous: true
                source: root.p.icon ?? ""
            }
            Image {
                anchors.fill: parent
                visible: box.image
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(660, 260)
                source: root.p.image ?? ""
            }
            Text {
                id: bigText
                anchors.centerIn: parent
                visible: box.big !== ""
                width: Math.min(implicitWidth, 294)
                text: box.big
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font.family: root.p.cjk ? Theme.font.cjk : Theme.font.sans
                font.pixelSize: box.big.length > 7 ? 24 : 42
                font.bold: true
            }
            Text {
                anchors.centerIn: parent
                visible: !!root.p.letter
                text: root.p.letter ?? ""
                font.family: "Noto Color Emoji"
                font.pixelSize: 68
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                visible: !!root.p.swatch
                text: root.p.swatch ?? ""
                color: root.p.dark ? "#ffffff" : "#08140f"
                font.family: Theme.font.mono
                font.pixelSize: 11
                font.bold: true
            }
            Icon {
                anchors.centerIn: parent
                visible: !!root.p.glyph && !root.p.icon && !box.image && !box.big && !root.p.letter && !root.p.swatch
                name: visible ? root.p.glyph : ""
                size: 46
                color: Theme.accent
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: root.row?.name ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 18
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: root.row?.sub ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 12
            }
        }
        Flow {
            Layout.fillWidth: true
            visible: (root.p.tags ?? []).length > 0
            spacing: 6
            Repeater {
                model: 5
                delegate: Rectangle {
                    id: tagBox
                    required property int index
                    readonly property string label: root.p.tags?.[index] ?? ""
                    visible: label !== ""
                    width: Math.min(tag.implicitWidth + 20, 200)
                    height: 24
                    radius: 12
                    color: Theme.alpha(Theme.accent, 0.12)
                    border.color: Theme.alpha(Theme.accent, 0.25)
                    Text {
                        id: tag
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, 180)
                        text: tagBox.label
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 11
                    }
                }
            }
        }
        Repeater {
            model: 3
            delegate: ColumnLayout {
                id: bar
                required property int index
                // [nombre, 0..100, texto, ¿acento?]
                readonly property var modelData: root.p.bars?.[index] ?? ["", 0, "", true]
                visible: index < (root.p.bars?.length ?? 0)
                readonly property color ink: modelData[3] ? Theme.accent : root.tone(modelData[1])
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: bar.modelData[0]; color: Theme.muted; font.family: Theme.font.sans; font.pixelSize: 11 }
                    Text { text: bar.modelData[2]; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: 11 }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.alpha(Theme.overlay, 0.12)
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(100, bar.modelData[1])) / 100
                        height: 6
                        radius: 3
                        color: bar.ink
                    }
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(76, code.implicitHeight + 20)
            visible: !!root.p.body
            radius: 14
            color: Theme.alpha(Theme.overlay, 0.08)
            border.color: Theme.alpha(Theme.accent, 0.25)
            clip: true
            Text {
                id: code
                x: 12
                y: 10
                width: parent.width - 24
                text: root.p.body ?? ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: root.p.bars?.length > 1 ? 2 : 4
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
        }
        Repeater {
            // Con barras o texto queda menos sitio (room).
            model: 4
            delegate: ColumnLayout {
                id: pair
                required property int index
                readonly property int room: root.p.bars?.length || root.p.body || box.image ? 2 : 4
                readonly property var modelData: root.p.kv?.[index] ?? ["", ""]
                visible: index < Math.min(room, root.p.kv?.length ?? 0)
                Layout.fillWidth: true
                spacing: 5
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: pair.modelData[0]; color: Theme.muted; font.family: Theme.font.sans; font.pixelSize: 12 }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        text: pair.modelData[1]
                        textFormat: Text.PlainText
                        elide: Text.ElideMiddle
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 11
                    }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.alpha(Theme.accent, 0.2) }
            }
        }
        Item { Layout.fillHeight: true }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: 5
                delegate: Action {
                    required property int index
                    readonly property var act: Launcher.acts[index] ?? null
                    visible: act !== null
                    label: act?.t ?? ""
                    hint: act?.k ?? ""
                    main: index === 0
                    onClicked: Launcher.run(act)
                }
            }
        }
    }
}
