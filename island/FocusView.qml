// Enfoque desplegado (540×206): duración, descanso, opciones y terminar.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    anchors.fill: parent
    anchors.leftMargin: 20
    anchors.rightMargin: 12
    anchors.topMargin: 8
    anchors.bottomMargin: 10
    spacing: 6

    RowLayout {
        spacing: 10
        Ring { value: Focus.fraction }
        Text {
            text: Focus.active ? Focus.clockText : "sin sesión"
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 20
        }
        Text {
            Layout.fillWidth: true
            text: !Focus.active ? "" : (Focus.paused ? "En pausa · " : Focus.phase === "break" ? "Descanso " : "Enfoque ") + Focus.round + "/4"
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 12
        }
        RoundIconButton {
            icon: Focus.active && !Focus.paused ? "pause" : "play"
            tooltip: !Focus.active ? "Empezar" : Focus.paused ? "Reanudar" : "Pausar"
            onClicked: Focus.active ? Focus.toggle() : Focus.start()
        }
        RoundIconButton {
            icon: "next"
            visible: Focus.active
            tooltip: "Saltar este bloque"
            onClicked: Focus.advance()
        }
        RoundIconButton {
            icon: "stop"
            visible: Focus.active
            tooltip: "Terminar el enfoque"
            onClicked: {
                IslandState.expanded = "";
                Focus.end();
            }
        }
        RoundIconButton {
            icon: "chevron-up"
            tooltip: "Contraer"
            onClicked: IslandState.expanded = ""
        }
    }
    RowLayout {
        spacing: 6
        Label { text: "duración" }
        Repeater {
            model: [25, 50]
            delegate: Chip {
                required property int modelData
                text: modelData + " min"
                on: Prefs.value("fo.dur") === modelData
                onClicked: {
                    Prefs.set("fo.dur", modelData);
                    if (Focus.phase === "work")
                        Focus.setLength();
                }
            }
        }
        Label { text: "descanso"; Layout.leftMargin: 10 }
        Repeater {
            model: [5, 10]
            delegate: Chip {
                required property int modelData
                text: modelData + " min"
                on: Prefs.value("fo.brk") === modelData
                onClicked: {
                    Prefs.set("fo.brk", modelData);
                    if (Focus.phase === "break")
                        Focus.setLength();
                }
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: [["fo.dnd", "No molestar", "bell-off"], ["fo.mute", "Silenciar Discord", "volume-mute"], ["fo.cc", "Vincular con Claude Code", "terminal"]]
            delegate: Chip {
                required property var modelData
                text: modelData[1]
                icon: modelData[2]
                on: Prefs.value(modelData[0])
                onClicked: Prefs.set(modelData[0], !Prefs.value(modelData[0]))
            }
        }
    }

    component Label: Text {
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 10
    }
}
