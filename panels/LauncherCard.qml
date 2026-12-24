import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import qs.services
import qs.components

// LauncherCard: la isla del lanzador (buscador, modos, lista, vista previa, pie).
// Los datos son de services/Launcher.qml; aquí solo se dibuja y se leen teclas.

Item {
    id: root
    property real radius: 14
    property bool live: false          // ¿hay animaciones de ambiente?
    readonly property real wanted: 68 + 64 + 520 + 44
    property string hoveredMode: ""
    signal typed

    function focusSearch() { input.forceActiveFocus(); }
    // Desde fuera (IPC): siempre empieza de cero.
    function put(t: string) {
        Launcher.setMode("home", "");
        input.text = t;
        Launcher.type(t);
    }

    // El mismo diseño que kitty: un solo plano translúcido (background_opacity
    // 0.60) y el borde de 2 px en degradado que niri pone a las ventanas. Sin
    // sombra ni halo: con esta opacidad se verían a través, como otra ventana.
    // En claro o sin desenfoque se sube la opacidad para que se pueda leer.
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Theme.alpha(Theme.surface, !Theme.blurOn ? 0.94 : Theme.light ? 0.75 : 0.6)
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: root.width; y2: root.height
                GradientStop { position: 0; color: Theme.accent }
                GradientStop { position: 1; color: Theme.colors.primaryContainer }
            }
            PathRectangle { width: root.width; height: root.height; radius: root.radius }
            PathRectangle { x: 2; y: 2; width: root.width - 4; height: root.height - 4; radius: root.radius - 2 }
        }
    }
    MouseArea { anchors.fill: parent }

    component Line: Rectangle { color: Theme.alpha(Theme.accent, 0.25) }
    component Mono: Text {
        textFormat: Text.PlainText
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: 11
    }

    component ModeChip: Rectangle {
        id: chip
        property var mode
        readonly property bool on: Launcher.mode === mode.id
        readonly property string label: mode.name + (mode.key ? " (prefijo " + mode.key + ")" : "")
        height: Theme.size.hit
        width: on ? 20 + 32 + caption.implicitWidth : Theme.size.hit
        radius: 10
        color: on ? Theme.accent : Theme.alpha(Theme.accent, area.containsMouse ? 0.24 : 0.12)
        Accessible.role: Accessible.PageTab
        Accessible.name: label
        Icon {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            name: chip.mode.icon
            size: 20
            color: chip.on ? Theme.accentFg : Theme.accent
        }
        Text {
            id: caption
            x: 40
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.on
            text: chip.mode.name + (chip.mode.key ? "  " + chip.mode.key : "")
            textFormat: Text.PlainText
            color: Theme.accentFg
            font.family: Theme.font.mono
            font.pixelSize: 12
            font.bold: true
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: root.hoveredMode = containsMouse && !chip.on ? chip.label : ""
            onClicked: {
                root.hoveredMode = "";
                Launcher.setMode(chip.mode.id, "");
                root.focusSearch();
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ---------- buscador ----------
        Item {
            Layout.fillWidth: true
            implicitHeight: 68
            clip: true
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 12
                Icon { name: "search"; size: 24; color: Theme.accent }
                Rectangle {
                    visible: Launcher.info.key !== ""
                    implicitWidth: pill.implicitWidth + 22
                    implicitHeight: 28
                    radius: 8
                    color: Theme.accent
                    Text {
                        id: pill
                        anchors.centerIn: parent
                        text: Launcher.info.key
                        color: Theme.accentFg
                        font.family: Theme.font.mono
                        font.pixelSize: 13
                        font.bold: true
                    }
                }
                TextInput {
                    id: input
                    Layout.fillWidth: true
                    focus: true
                    clip: true
                    maximumLength: 300
                    color: Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.4)
                    font.family: Theme.font.mono
                    font.pixelSize: 18
                    Accessible.role: Accessible.EditableText
                    Accessible.name: "Buscar"
                    cursorDelegate: Rectangle {
                        id: caret
                        width: 2
                        color: Theme.accent
                        SequentialAnimation {
                            running: root.live
                            loops: Animation.Infinite
                            onRunningChanged: if (!running) caret.opacity = 1
                            PropertyAction { target: caret; property: "opacity"; value: 1 }
                            PauseAnimation { duration: 550 }
                            PropertyAction { target: caret; property: "opacity"; value: 0 }
                            PauseAnimation { duration: 550 }
                        }
                    }
                    onTextEdited: {
                        root.typed();
                        Launcher.type(text);
                    }
                    Connections {
                        target: Launcher
                        function onTextReset(text) { input.text = text; }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !input.text && !input.preeditText
                        text: Launcher.info.ph
                        color: Theme.muted
                        font: input.font
                    }
                    Keys.onPressed: ev => ev.accepted = root.key(ev)
                }
                Rectangle {
                    visible: Launcher.badge !== ""
                    implicitWidth: badge.implicitWidth + 20
                    implicitHeight: 26
                    radius: 8
                    color: "transparent"
                    border.color: Theme.accent
                    Mono { id: badge; anchors.centerIn: parent; text: Launcher.badge; color: Theme.accent }
                }
                Rectangle {
                    implicitWidth: esc.implicitWidth + 16
                    implicitHeight: 24
                    radius: 8
                    color: "transparent"
                    border.color: Theme.alpha(Theme.accent, 0.25)
                    Mono { id: esc; anchors.centerIn: parent; text: "Esc" }
                }
            }
            Line { anchors.bottom: parent.bottom; width: parent.width; height: 1 }
            // Luz que recorre el borde de abajo.
            Rectangle {
                id: sweep
                visible: root.live
                anchors.bottom: parent.bottom
                width: parent.width * 0.3
                height: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: Theme.accent }
                    GradientStop { position: 1; color: "transparent" }
                }
                NumberAnimation on x {
                    running: root.live
                    loops: Animation.Infinite
                    from: -root.width * 0.3
                    to: root.width
                    duration: 2800
                    easing.type: Easing.InOutSine
                }
            }
        }

        // ---------- modos ----------
        Item {
            Layout.fillWidth: true
            implicitHeight: 64
            Row {
                id: chipRow
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Repeater {
                    model: Launcher.chips
                    delegate: ModeChip {
                        required property var modelData
                        mode: modelData
                    }
                }
                // f, ? y la GPU solo tienen chip mientras se usan.
                ModeChip {
                    visible: Launcher.info.hidden === true
                    mode: Launcher.info
                }
            }
            // Nombre del modo bajo el ratón (un popup por chip sería caro).
            Mono {
                anchors.left: chipRow.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: root.hoveredMode
            }
            Line { anchors.bottom: parent.bottom; width: parent.width; height: 1 }
        }

        // ---------- lista y vista previa ----------
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            ListView {
                id: list
                Layout.preferredWidth: root.width * 0.57
                Layout.fillHeight: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                clip: true
                leftMargin: 12
                rightMargin: 12
                boundsBehavior: Flickable.StopAtBounds
                highlightFollowsCurrentItem: false
                currentIndex: Launcher.index
                cacheBuffer: 200
                // El modelo son huecos vacíos: al teclear solo se añaden o quitan los
                // que sobran, y cada fila vuelve a leer Launcher.rows[i]. Así no se
                // destruyen y crean todas las filas en cada tecla.
                model: ListModel { id: slots }
                function sync() {
                    const n = Launcher.rows.length;
                    if (slots.count > n)
                        slots.remove(n, slots.count - n);
                    while (slots.count < n)
                        slots.append({});
                }
                Component.onCompleted: sync()
                Connections {
                    target: Launcher
                    function onRowsChanged() { list.sync(); }
                    function onIndexChanged() { Qt.callLater(list.show); }
                    function onGenChanged() { Qt.callLater(list.show); }
                }
                function show() {
                    if (Launcher.index <= 0)
                        positionViewAtBeginning();
                    else
                        positionViewAtIndex(Launcher.index, ListView.Contain);
                }
                delegate: LauncherRow {
                    width: list.width - 24
                }
                Column {
                    anchors.centerIn: parent
                    visible: slots.count === 0
                    spacing: 8
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Launcher.info.icon; size: 32; color: Theme.alpha(Theme.muted, 0.6) }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Launcher.mode === "proc" && !Launcher.text ? "Midiendo…" : Launcher.text || Launcher.mode === "win" ? "Sin resultados" : Launcher.info.ph
                        color: Theme.muted
                        font.family: Theme.font.mono
                        font.pixelSize: 13
                    }
                }
            }
            Line { Layout.fillHeight: true; implicitWidth: 1 }
            LauncherPreview {
                Layout.fillWidth: true
                Layout.fillHeight: true
                live: root.live
            }
        }

        // ---------- pie ----------
        Item {
            Layout.fillWidth: true
            implicitHeight: 44
            Line { width: parent.width; height: 1 }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 16
                Mono { text: Launcher.asking ? "Enter confirmar" : "↑↓ mover" }
                Mono { text: Launcher.asking ? "Esc cancelar" : "Enter abrir" }
                Mono { visible: !Launcher.asking; text: "Tab sección" }
                Mono { visible: !Launcher.asking; text: "Ctrl+Tab modo" }
                Mono { visible: !Launcher.asking; text: "Alt+1–9 elegir" }
                Mono {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    color: Launcher.note ? Theme.accent : Theme.muted
                    text: Launcher.note || Launcher.rows.length + (Launcher.rows.length === 1 ? " resultado · " : " resultados · ") + Launcher.took + " ms"
                }
            }
        }
    }

    // ---------- teclado ----------
    function key(ev): bool {
        const ctrl = ev.modifiers & Qt.ControlModifier, alt = ev.modifiers & Qt.AltModifier, shift = ev.modifiers & Qt.ShiftModifier;
        const enter = ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter;
        if (Launcher.asking) {
            // Solo Enter o Esc. Una tecla mantenida no confirma nada.
            if (enter && !ev.isAutoRepeat)
                Launcher.confirm();
            else if (ev.key === Qt.Key_Escape)
                Launcher.asking = null;
            return true;
        }
        if (alt && ev.key >= Qt.Key_1 && ev.key <= Qt.Key_9) {
            const i = ev.key - Qt.Key_1;
            if (i < Launcher.rows.length) {
                Launcher.select(i);
                Launcher.activate(0);
            }
            return true;
        }
        if (ev.key === Qt.Key_Escape)
            Panels.close();
        else if (enter) {
            if (!ev.isAutoRepeat)
                Launcher.activate(ctrl ? 1 : 0);
        } else if (ev.key === Qt.Key_Tab && !ctrl)
            Launcher.section(1);
        else if (ev.key === Qt.Key_Backtab && !ctrl)
            Launcher.section(-1);
        else if (ev.key === Qt.Key_Tab || ev.key === Qt.Key_Backtab)
            Launcher.stepMode(shift || ev.key === Qt.Key_Backtab ? -1 : 1);
        else if (ev.key === Qt.Key_Down)
            Launcher.move(1);
        else if (ev.key === Qt.Key_Up)
            Launcher.move(-1);
        else if (ev.key === Qt.Key_PageDown)
            Launcher.select(Math.min(Launcher.rows.length - 1, Launcher.index + 8));
        else if (ev.key === Qt.Key_PageUp)
            Launcher.select(Math.max(0, Launcher.index - 8));
        else if (ev.key === Qt.Key_Backspace)
            return Launcher.backspace();
        else if (ctrl && !ev.isAutoRepeat && Launcher.key(ev.key))
            return true;
        else if (ctrl && ev.key === Qt.Key_J)
            Launcher.move(1);
        else if (ctrl && ev.key === Qt.Key_K)
            Launcher.move(-1);
        else
            return false;
        return true;
    }
}
