// ShotLayer: capa a pantalla completa para capturar (mockup). Arrastrar marca la
// zona; Intro captura, Esc cancela. Una por monitor.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

PanelWindow {
    id: win

    required property ShellScreen modelData
    screen: modelData

    readonly property bool active: Panels.current === "shot" && (Panels.output === "" || Panels.output === modelData.name)
    property string mode: "region"   // region | window | screen
    property rect area: Qt.rect(0, 0, 0, 0)
    readonly property bool hasArea: mode === "screen" || (mode === "region" && area.width >= 4 && area.height >= 4)
    // Lo marcado, en coordenadas locales.
    readonly property rect shown: mode === "screen" ? Qt.rect(0, 0, width, height) : area

    visible: active && !Capture.hidden
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niri-shell-shot"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    onActiveChanged: {
        if (!active)
            return;
        mode = "region";
        area = Qt.rect(0, 0, 0, 0);
        Capture.reset();
        Capture.detect();
    }

    // Coordenadas globales (lógicas), las que entienden grim y el grabador.
    function global(): var {
        const r = shown;
        return {x: Math.round(modelData.x + r.x), y: Math.round(modelData.y + r.y), w: Math.round(r.width), h: Math.round(r.height)};
    }
    function grimGeometry(): string {
        const g = global();
        return g.x + "," + g.y + " " + g.w + "x" + g.h;
    }
    function snap() {
        if (mode === "window")
            Capture.shotWindow();
        else if (mode === "screen")
            Capture.shotOutput(modelData.name);
        else if (hasArea)
            Capture.shotRegion(grimGeometry());
    }
    function record() {
        const g = global();
        if (mode === "screen")
            Capture.record(modelData.name, "");
        else if (hasArea)
            Capture.record("", g.w + "x" + g.h + "+" + g.x + "+" + g.y);
    }

    // Oscurece todo menos lo marcado (cuatro franjas).
    component Shade: Rectangle { color: Qt.rgba(0.04, 0.03, 0.015, 0.45) }
    readonly property rect hole: hasArea || (mode === "region" && drag.pressed) ? shown : Qt.rect(0, 0, 0, 0)
    Shade { width: win.width; height: win.hole.y }
    Shade { y: win.hole.y + win.hole.height; width: win.width; height: win.height - y }
    Shade { y: win.hole.y; width: win.hole.x; height: win.hole.height }
    Shade { x: win.hole.x + win.hole.width; y: win.hole.y; width: win.width - x; height: win.hole.height }

    Rectangle {
        visible: win.hole.width > 0
        x: win.hole.x
        y: win.hole.y
        width: win.hole.width
        height: win.hole.height
        color: "transparent"
        border.width: 2
        border.color: "white"
        Text {
            y: parent.y > 26 ? -22 : 8
            x: parent.y > 26 ? 0 : 8
            text: Math.round(parent.width) + " × " + Math.round(parent.height)
            color: "white"
            style: Text.Outline
            styleColor: "black"
            font.family: Theme.font.mono
            font.pixelSize: 12
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: win.mode === "region" ? Qt.CrossCursor : Qt.ArrowCursor
        property point start
        onPressed: ev => {
            if (win.mode !== "region")
                return;
            start = Qt.point(ev.x, ev.y);
            win.area = Qt.rect(ev.x, ev.y, 0, 0);
            Capture.textReady = false;
        }
        onPositionChanged: ev => {
            if (!pressed || win.mode !== "region")
                return;
            const x = Math.max(0, Math.min(win.width, ev.x));
            const y = Math.max(0, Math.min(win.height, ev.y));
            win.area = Qt.rect(Math.min(start.x, x), Math.min(start.y, y), Math.abs(x - start.x), Math.abs(y - start.y));
        }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Panels.close()
        Keys.onReturnPressed: win.snap()
        Keys.onEnterPressed: win.snap()
    }

    component Action: Rectangle {
        id: action
        property string label
        property bool primary: false
        property bool on: false
        property bool available: true
        property string hint
        signal clicked
        implicitHeight: Theme.size.hit
        implicitWidth: caption.implicitWidth + 32
        radius: 14
        opacity: available ? 1 : 0.4
        color: primary || on ? Theme.accent : Theme.alpha(Theme.overlay, area_.containsMouse && available ? 0.08 : 0)
        border.width: primary || on ? 0 : 1
        border.color: Theme.alpha(Theme.overlay, 0.18)
        Text {
            id: caption
            anchors.centerIn: parent
            text: action.label
            color: action.primary || action.on ? Theme.accentFg : Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
            font.weight: Font.Medium
        }
        MouseArea {
            id: area_
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: action.available ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (action.available)
                action.clicked()
        }
        Tooltip {
            target: action
            text: action.hint
            shown: area_.containsMouse && action.hint !== ""
        }
    }

    Glass {
        id: toolbar
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 90
        width: tools.implicitWidth + 12
        height: tools.implicitHeight + 12
        radius: 24
        MouseArea { anchors.fill: parent }
        RowLayout {
            id: tools
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: [{id: "region", label: "Región"}, {id: "window", label: "Ventana"}, {id: "screen", label: "Pantalla"}]
                delegate: Action {
                    required property var modelData
                    label: modelData.label
                    on: win.mode === modelData.id
                    hint: modelData.id === "window" ? "La ventana que tenía el foco" : ""
                    onClicked: {
                        win.mode = modelData.id;
                        Capture.textReady = false;
                    }
                }
            }
            Rectangle {
                implicitWidth: 1
                implicitHeight: 28
                color: Theme.alpha(Theme.overlay, 0.25)
            }
            Action {
                label: "Capturar"
                primary: true
                available: win.mode === "window" || win.hasArea
                hint: available ? "" : "Arrastra para marcar una zona"
                onClicked: win.snap()
            }
            Action {
                label: Capture.reading ? "Leyendo…" : "OCR"
                available: Capture.hasOcr && win.hasArea && !Capture.reading
                hint: !Capture.hasOcr ? "Falta tesseract: sudo pacman -S tesseract tesseract-data-spa tesseract-data-eng"
                    : (win.hasArea ? "Leer el texto de la zona" : "Marca una zona")
                onClicked: Capture.readText(win.grimGeometry())
            }
            Action {
                label: "Grabar"
                available: Capture.hasRecorder && win.hasArea && !Capture.recording
                hint: !Capture.hasRecorder ? "Falta el grabador: sudo pacman -S gpu-screen-recorder"
                    : (Capture.recording ? "Ya se está grabando" : (win.hasArea ? "Con el audio del sistema, sin micrófono" : "Elige región o pantalla"))
                onClicked: win.record()
            }
            RoundIconButton {
                icon: "close"
                onClicked: Panels.close()
            }
        }
    }

    Glass {
        visible: Capture.textReady
        width: 320
        height: result.implicitHeight + 28
        radius: 20
        // Junto a la selección si cabe; si no, centrado.
        x: win.shown.x + win.shown.width + 16 + width < win.width ? win.shown.x + win.shown.width + 16
            : (win.shown.x - width - 16 > 0 ? win.shown.x - width - 16 : (win.width - width) / 2)
        y: Math.max(16, Math.min(win.shown.y, toolbar.y - height - 12))
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            id: result
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 8
            Text {
                text: Capture.text ? "Texto reconocido" : "No se reconoció texto"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 14
                font.bold: true
            }
            Flickable {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(240, recognized.implicitHeight)
                visible: Capture.text !== ""
                clip: true
                contentHeight: recognized.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    id: recognized
                    width: parent.width
                    readOnly: true
                    selectByMouse: true
                    text: Capture.text
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                    color: Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.4)
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
            }
            Action {
                Layout.fillWidth: true
                visible: Capture.text !== ""
                label: "Copiar texto"
                primary: true
                onClicked: {
                    Quickshell.clipboardText = Capture.text;
                    Panels.close();
                }
            }
        }
    }
}
