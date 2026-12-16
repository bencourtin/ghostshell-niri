import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.services

Item {
    id: root
    component MixerRow: RowLayout {
        id: row
        required property string label
        required property var nodes
        property bool master: false
        readonly property var readyNodes: nodes.filter(n => n?.ready && n.audio)
        readonly property bool muted: readyNodes.length > 0 && readyNodes.every(n => n.audio.muted)
        readonly property real volume: Math.max(0, ...readyNodes.map(n => n.audio.volume))
        spacing: 8
        implicitHeight: Theme.size.hit

        RoundIconButton {
            available: row.readyNodes.length > 0
            icon: row.master ? Audio.speakerIcon : row.muted || row.volume === 0 ? "volume-mute" : row.volume < 0.4 ? "volume-low" : "volume"
            filledBg: Theme.alpha(Theme.overlay, row.muted ? 0.18 : 0.08)
            tooltip: (row.muted ? "Activar " : "Silenciar ") + row.label
            onClicked: {
                const mute = !row.muted;
                for (const n of row.readyNodes) n.audio.muted = mute;
            }
        }
        Text {
            Layout.preferredWidth: 84
            text: row.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Slider {
            id: slider
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.size.hit
            enabled: row.readyNodes.length > 0
            value: Math.min(1, row.volume)
            stepSize: 0.01
            Accessible.name: "Volumen de " + row.label
            onMoved: {
                const level = value;
                for (const n of row.readyNodes) n.audio.volume = level;
            }
            background: Rectangle {
                x: slider.leftPadding
                y: (slider.height - height) / 2
                width: slider.availableWidth
                height: 5
                radius: 3
                color: Theme.alpha(Theme.overlay, 0.15)
                Rectangle {
                    width: parent.width * slider.visualPosition
                    height: parent.height
                    radius: 3
                    color: row.muted ? Theme.muted : Theme.accent
                }
            }
            handle: Rectangle {
                x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                y: (slider.height - height) / 2
                implicitWidth: 16
                implicitHeight: 16
                radius: 8
                color: row.muted ? Theme.muted : Theme.accent
            }
        }
        Text {
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignRight
            text: row.muted ? "mudo" : Math.round(row.volume * 100) + "%"
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            Flickable {
                id: strip
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.size.hit
                contentWidth: chips.width
                contentHeight: height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Row {
                    id: chips
                    spacing: 4
                    Repeater {
                        model: Audio.outputs
                        delegate: Rectangle {
                            id: choice
                            required property var modelData
                            readonly property bool selected: Audio.selected(modelData)
                            // Reparten el ancho por igual; si son muchas, se desplazan.
                            width: Math.max(96, (strip.width - chips.spacing * (Audio.outputs.length - 1)) / Audio.outputs.length)
                            height: Theme.size.hit
                            radius: 14
                            color: selected ? Theme.accent : "transparent"
                            border.color: selected ? Theme.accent : Theme.alpha(Theme.overlay, 0.2)
                            Text {
                                id: title
                                anchors.fill: parent
                                anchors.margins: 6
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: choice.modelData.name
                                textFormat: Text.PlainText
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                color: choice.selected ? Theme.accentFg : Theme.text
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.selectOutput(choice.modelData) }
                        }
                    }
                }
            }
            RoundIconButton { icon: "close"; tooltip: "Cerrar mezclador"; onClicked: Panels.close() }
        }
        MixerRow {
            Layout.fillWidth: true
            visible: !!Audio.sink
            master: true
            label: "General"
            nodes: Audio.sink ? [Audio.sink] : []
        }
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: ScriptModel { values: Audio.apps; objectProp: "key" }
            delegate: MixerRow {
                required property var modelData
                width: ListView.view.width
                label: modelData.name
                nodes: modelData.nodes
            }
            Text {
                anchors.centerIn: parent
                visible: Audio.apps.length === 0
                text: Audio.sink ? "Sin aplicaciones reproduciendo audio" : "Sin salida de audio"
                font.family: Theme.font.sans
                font.pixelSize: Theme.font.body
                color: Theme.muted
            }
        }
    }
}
