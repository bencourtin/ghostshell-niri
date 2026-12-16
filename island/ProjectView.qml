// Proyecto desplegado (560×214): rama, cambios, servicios y "Abrir".

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

ColumnLayout {
    id: root
    anchors.fill: parent
    anchors.leftMargin: 20
    anchors.rightMargin: 12
    anchors.topMargin: 8
    anchors.bottomMargin: 12
    spacing: 8

    Component.onCompleted: Project.checkServices()

    RowLayout {
        spacing: 10
        Icon { name: "folder"; color: Theme.accent }
        Text {
            text: Project.info?.name ?? ""
            textFormat: Text.PlainText
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 14
            font.weight: Font.Bold
        }
        Text {
            Layout.fillWidth: true
            text: (Project.info?.path ?? "").replace(Quickshell.env("HOME"), "~")
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        RoundIconButton {
            icon: "eye"
            tooltip: "No volver a mostrar este repo"
            onClicked: {
                IslandState.expanded = "";
                Project.hide();
            }
        }
        RoundIconButton {
            icon: "chevron-up"
            tooltip: "Contraer"
            onClicked: IslandState.expanded = ""
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        Tag { text: (Project.info?.branch ?? "") + " · " + (Project.info?.ahead ?? 0) + " por subir, " + (Project.info?.behind ?? 0) + " por bajar" }
        Repeater {
            model: Project.info?.files ?? []
            delegate: Tag {
                required property string modelData
                text: modelData
            }
        }
        Tag {
            visible: (Project.info?.changes ?? 0) > 3
            text: "+" + ((Project.info?.changes ?? 0) - 3)
        }
    }
    RowLayout {
        spacing: 8
        Label { text: "servicios" }
        Repeater {
            model: Project.services
            delegate: Row {
                required property var modelData
                spacing: 6
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: modelData.active ? Theme.accent : Theme.alpha(Theme.overlay, 0.3)
                }
                Label { text: modelData.name + (modelData.active ? "" : " (parado)") }
            }
        }
    }
    Item { Layout.fillHeight: true }
    RowLayout {
        spacing: 8
        Label { text: "abrir en" }
        Repeater {
            model: [["code-oss", "Code-OSS"], ["zed", "Zed"]]
            delegate: Chip {
                required property var modelData
                text: modelData[1]
                on: Project.editor === modelData[0]
                onClicked: Prefs.set("pj.ed", modelData[0])
            }
        }
        Item { Layout.fillWidth: true }
        Chip {
            text: "Abrir"
            icon: "code"
            on: true
            onClicked: {
                Project.open();
                IslandState.expanded = "";
            }
        }
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 11
    }
    component Tag: Rectangle {
        property alias text: inner.text
        width: Math.min(inner.implicitWidth + 22, 320)
        height: 28
        radius: 14
        color: Theme.alpha(Theme.overlay, 0.09)
        Text {
            id: inner
            anchors.fill: parent
            anchors.leftMargin: 11
            anchors.rightMargin: 11
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideMiddle
            textFormat: Text.PlainText
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
    }
}
