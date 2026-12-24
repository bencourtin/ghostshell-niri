import QtQuick
import Quickshell.Widgets
import qs.services
import qs.components
import "../services/Fuzzy.js" as Fuzzy

// LauncherRow: una fila de resultados. Se reutiliza: su contenido sale de
// Launcher.rows[index] y cambia sin volver a crearse.

Column {
    id: row
    required property int index
    readonly property var data_: Launcher.rows[index] ?? null
    readonly property bool on: Launcher.index === index
    readonly property string head: data_ && Launcher.rows[index - 1]?.group !== data_.group ? data_.group : ""

    transform: Translate { id: shift }
    // Entrada en cascada al abrir o cambiar de modo, no en cada tecla.
    Connections {
        target: Launcher
        function onEntered() { row.arrive(); }
    }
    Component.onCompleted: if (Date.now() - Launcher.enteredAt < 150) arrive()
    function arrive() {
        if (Launcher.reduced || index > 12)
            return;
        enter.stop();
        opacity = 0;
        shift.x = -8;
        enter.start();
    }
    SequentialAnimation {
        id: enter
        PauseAnimation { duration: Math.max(0, Math.min(row.index, 12)) * 28 * Theme.anim.scale }
        ParallelAnimation {
            NumberAnimation { target: row; property: "opacity"; to: 1; duration: 200 * Theme.anim.scale; easing.type: Easing.OutCubic }
            NumberAnimation { target: shift; property: "x"; to: 0; duration: 340 * Theme.anim.scale; easing.type: Easing.OutCubic }
        }
        onStopped: {
            row.opacity = 1;
            shift.x = 0;
        }
    }

    Text {
        visible: row.head !== ""
        text: row.head
        textFormat: Text.PlainText
        leftPadding: 10
        topPadding: 8
        bottomPadding: 4
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 10
        font.letterSpacing: 0.8
    }
    Rectangle {
        width: parent.width
        height: 52
        radius: 16
        color: area.containsMouse && !row.on ? Theme.alpha(Theme.accent, 0.07) : "transparent"
        Accessible.role: Accessible.ListItem
        Accessible.name: row.data_ ? row.data_.name + ". " + (row.data_.sub ?? "") : ""
        Accessible.selected: row.on
        Rectangle {
            anchors.fill: parent
            visible: row.on
            radius: 16
            border.width: 1.5
            border.color: Theme.accent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.alpha(Theme.accent, 0.28) }
                GradientStop { position: 1; color: Theme.alpha(Theme.accent, 0.09) }
            }
        }
        Rectangle {
            id: tile
            readonly property bool real: !!row.data_?.icon
            readonly property string letter: row.data_?.letter ?? ""
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 38
            height: 38
            radius: 12
            color: row.data_?.swatch ? row.data_.swatch : real || letter ? "transparent" : Theme.alpha(Theme.accent, 0.16)
            IconImage {
                anchors.fill: parent
                anchors.margins: 2
                visible: tile.real
                asynchronous: true
                source: row.data_?.icon ?? ""
            }
            Text {
                anchors.centerIn: parent
                visible: tile.letter !== ""
                text: tile.letter
                font.family: "Noto Color Emoji"
                font.pixelSize: 26
            }
            Icon {
                anchors.centerIn: parent
                visible: !tile.real && !tile.letter && !row.data_?.swatch
                name: visible ? row.data_?.glyph ?? "apps" : ""
                size: 22
                color: Theme.accent
            }
            // En marcha.
            Rectangle {
                visible: row.data_?.running ?? false
                x: 29
                y: 29
                width: 11
                height: 11
                radius: 6
                color: "#4ade80"
                border.width: 2
                border.color: Theme.surface
            }
        }
        Text {
            id: hint
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: row.data_?.hint || (row.on ? "Enter" : row.index < 9 ? "Alt+" + (row.index + 1) : "")
            textFormat: Text.PlainText
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 10
        }
        Column {
            anchors.left: tile.right
            anchors.leftMargin: 12
            anchors.right: hint.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                text: row.data_ ? Fuzzy.mark(row.data_.name.slice(0, 140), row.data_.at, Theme.accent.toString()) : ""
                textFormat: Text.StyledText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: (row.data_?.sub ?? "").slice(0, 160)
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 11
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // Primer clic elige; sobre la elegida, abre.
            onClicked: {
                if (row.on)
                    Launcher.activate(0);
                else
                    Launcher.select(row.index);
            }
            onDoubleClicked: Launcher.activate(0)
        }
    }
}
