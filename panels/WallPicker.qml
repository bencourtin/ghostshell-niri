// WallPicker: selector rápido de fondos, abajo y centrado (mockup).
// Ver services/WallPickerState.qml.  ← → cambia, Intro aplica, Esc cancela.

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

Glass {
    id: root
    radius: 28
    implicitHeight: body.implicitHeight + 28

    function focusPicker() {
        keys.forceActiveFocus();
    }

    MouseArea { anchors.fill: parent }

    component Pill: Rectangle {
        id: pill
        property string label
        property string icon
        property bool on: false
        property bool available: true
        signal clicked
        implicitHeight: Theme.size.hit
        implicitWidth: caption.implicitWidth + (icon ? 56 : 32)
        radius: 14
        opacity: available ? 1 : 0.45
        color: on ? Theme.accent : Theme.alpha(Theme.overlay, area.containsMouse ? 0.08 : 0)
        border.width: 1
        border.color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.2)
        Icon {
            visible: pill.icon !== ""
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            name: pill.icon
            size: 16
            color: pill.on ? Theme.accentFg : Theme.text
        }
        Text {
            id: caption
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: pill.icon ? 12 : 0
            text: pill.label
            color: pill.on ? Theme.accentFg : Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
            font.weight: Font.Medium
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: pill.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    component Thumb: Rectangle {
        id: thumb
        property string source
        property string tag
        property bool on: false
        signal clicked
        width: 136
        height: 86
        radius: 16
        color: Theme.surface2
        border.width: 4
        border.color: on ? Theme.accent : "transparent"
        clip: true
        Image {
            anchors.fill: parent
            anchors.margins: 4
            source: thumb.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 320
        }
        Text {
            x: 10
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            width: parent.width - 20
            text: thumb.tag
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: "white"
            style: Text.Outline
            styleColor: Qt.rgba(0, 0, 0, 0.6)
            font.family: Theme.font.sans
            font.pixelSize: 11
            font.weight: Font.Bold
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: thumb.clicked()
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: WallPickerState.cancel()
        Keys.onLeftPressed: if (WallPickerState.tab === "local") WallPickerState.step(-1)
        Keys.onRightPressed: if (WallPickerState.tab === "local") WallPickerState.step(1)
        Keys.onReturnPressed: WallPickerState.apply()
    }

    DropArea {
        anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: drop => {
            if (drop.hasUrls) {
                WallPickerState.load(drop.urls);
                drop.accept(Qt.CopyAction);
            }
        }
    }

    ColumnLayout {
        id: body
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10

        // ---------- pestañas y búsqueda ----------
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Pill {
                label: "Mis fondos"
                on: WallPickerState.tab === "local"
                onClicked: {
                    WallPickerState.tab = "local";
                    root.focusPicker();
                }
            }
            Pill {
                label: "Wallhaven"
                on: WallPickerState.tab === "web"
                onClicked: {
                    WallPickerState.tab = "web";
                    search.forceActiveFocus();
                }
            }
            Rectangle {
                visible: WallPickerState.tab === "web"
                Layout.fillWidth: true
                implicitHeight: Theme.size.hit
                radius: 14
                color: Theme.alpha(Theme.overlay, 0.06)
                border.width: 1
                border.color: search.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.22)
                TextInput {
                    id: search
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.4)
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    text: WallPickerState.query
                    onTextEdited: WallPickerState.query = text
                    Keys.onReturnPressed: WallPickerState.search()
                    Keys.onEscapePressed: WallPickerState.cancel()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "bosque, atardecer, shanghai…"
                        color: Theme.muted
                        font: search.font
                    }
                }
            }
            Pill {
                visible: WallPickerState.tab === "web"
                label: "Buscar"
                on: true
                onClicked: WallPickerState.search()
            }
            Pill {
                visible: WallPickerState.tab === "web"
                label: WallPickerState.sorts[WallPickerState.sortIndex][1]
                onClicked: WallPickerState.nextSort()
            }
            Item {
                visible: WallPickerState.tab === "local"
                Layout.fillWidth: true
            }
        }

        // ---------- miniaturas ----------
        ListView {
            id: strip
            visible: WallPickerState.tab === "local"
            Layout.fillWidth: true
            implicitHeight: 86
            orientation: ListView.Horizontal
            spacing: 10
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: Wallpapers.model
            delegate: Thumb {
                required property string filePath
                required property string fileBaseName
                source: "file://" + filePath
                tag: fileBaseName
                on: filePath === (WallPickerState.chosen || Wallpapers.current)
                onClicked: WallPickerState.pick(filePath)
            }
            // La rueda vertical desplaza la tira.
            WheelHandler {
                onWheel: event => strip.contentX = Math.max(0, Math.min(strip.contentWidth - strip.width, strip.contentX - event.angleDelta.y))
            }
        }
        ListView {
            id: web
            visible: WallPickerState.tab === "web"
            Layout.fillWidth: true
            implicitHeight: 86
            orientation: ListView.Horizontal
            spacing: 10
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: WallPickerState.results
            delegate: Thumb {
                required property var modelData
                source: modelData.thumb
                tag: modelData.resolution
                on: WallPickerState.chosen.indexOf("wallhaven-" + modelData.id + ".") >= 0
                onClicked: WallPickerState.pickWeb(modelData)
            }
            WheelHandler {
                onWheel: event => web.contentX = Math.max(0, Math.min(web.contentWidth - web.width, web.contentX - event.angleDelta.y))
            }
        }
        RowLayout {
            visible: WallPickerState.tab === "web" || WallPickerState.status !== ""
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: WallPickerState.status || "Wallhaven · solo SFW · ≥1920×1080"
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            Text {
                visible: WallPickerState.tab === "web"
                text: "Abrir en el navegador"
                color: Theme.accent
                font.family: Theme.font.mono
                font.pixelSize: 11
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -12
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["xdg-open", WallPickerState.webUrl]);
                        WallPickerState.cancel();
                    }
                }
            }
        }

        // ---------- pie ----------
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: "matugen"
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 12
            }
            Repeater {
                model: [Theme.accent, Theme.colors.secondary, Theme.warm, Theme.surface2]
                delegate: Rectangle {
                    required property color modelData
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 16
                    color: modelData
                    border.width: 1
                    border.color: Theme.alpha(Theme.overlay, 0.25)
                }
            }
            Item { Layout.fillWidth: true }
            Pill {
                label: Theme.light ? "Claro" : "Oscuro"
                icon: Theme.light ? "sun" : "moon"
                onClicked: Config.theme.mode = Theme.light ? "dark" : "light"
            }
            Pill {
                label: "Aleatorio"
                available: WallPickerState.tab === "local"
                onClicked: WallPickerState.random()
            }
            Pill {
                label: "Cancelar"
                onClicked: WallPickerState.cancel()
            }
            Pill {
                label: "Aplicar"
                on: true
                available: !WallPickerState.downloading
                onClicked: WallPickerState.apply()
            }
        }
    }
}
