// Tarjeta desplegada (520×176): significado oculto y tres notas.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    anchors.fill: parent
    anchors.leftMargin: 22
    anchors.rightMargin: 14
    anchors.topMargin: 6
    anchors.bottomMargin: 12
    spacing: 2

    RowLayout {
        Text {
            Layout.fillWidth: true
            text: !Hsk.card ? "Repaso al día" : "Repaso · " + (Hsk.card.lv ? "HSK " + Hsk.card.lv : "mía")
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        Text {
            text: "hoy " + Hsk.done + "/" + Hsk.goal
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        RoundIconButton {
            icon: "chevron-up"
            tooltip: "Contraer"
            onClicked: IslandState.expanded = ""
        }
    }
    RowLayout {
        spacing: 16
        Text {
            text: Hsk.card?.h ?? "Nada pendiente"
            color: Theme.text
            font.family: Theme.font.cjk
            font.pixelSize: Hsk.card ? (Hsk.card.h.length > 6 ? 24 : 40) : 20
        }
        Text {
            text: Hsk.card?.p ?? ""
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 15
        }
        Text {
            Layout.fillWidth: true
            text: Hsk.revealed ? Hsk.card?.es ?? "" : ""
            elide: Text.ElideRight
            color: Theme.accent
            font.family: Theme.font.sans
            font.pixelSize: 16
        }
    }
    Item { Layout.fillHeight: true }
    Chip {
        visible: Hsk.card !== null && !Hsk.revealed
        text: "Mostrar significado"
        on: true
        onClicked: Hsk.revealed = true
    }
    RowLayout {
        visible: Hsk.card !== null && Hsk.revealed
        spacing: 8
        Repeater {
            model: ["Otra vez", "Bien", "Fácil"]
            delegate: Chip {
                required property string modelData
                required property int index
                text: modelData + " · " + Hsk.next(index)
                on: index === 1
                onClicked: Hsk.grade(index)
            }
        }
    }
}
