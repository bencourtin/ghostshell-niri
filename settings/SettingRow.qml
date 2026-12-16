import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components
import "Keys.js" as KeyNames

// SettingRow: una fila del esquema. El control depende de su tipo; las no
// implementadas se ven atenuadas con el motivo en lugar de la pista.

ColumnLayout {
    id: root

    property string rowId
    property string warn: ""
    signal run(string id)

    readonly property var row: Prefs.rows[rowId]
    readonly property string blocked: Prefs.na(rowId)
    readonly property var value: row.t === "btn" ? undefined : Prefs.shown(rowId)
    readonly property bool changed: Prefs.changed(rowId)
    property bool capturing: false
    property var mods: ({})
    property bool confirm: false      // servicios: segundo clic

    Layout.fillWidth: true
    spacing: 4

    function commit(v: var) {
        if (rowId === "st.oll" || rowId === "st.dock") {
            if (!confirm) {
                confirm = true;
                forget.restart();
                return;
            }
            confirm = false;
            Prefs.enableService(rowId, v);
            return;
        }
        Prefs.set(rowId, v);
    }
    Timer {
        id: forget
        interval: 4000
        onTriggered: root.confirm = false
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.alpha(Theme.overlay, 0.10)
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.minimumHeight: 52
        spacing: 12
        opacity: root.blocked ? 0.45 : 1

        Rectangle {
            implicitWidth: 36
            implicitHeight: 36
            radius: 12
            color: Theme.alpha(Theme.accent, 0.14)
            Icon {
                anchors.centerIn: parent
                name: root.row.i
                color: Theme.accent
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.minimumWidth: 150
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: root.row.l
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.rowId === "gp.lim" ? (Prefs.gpuCommand || root.row.h) : root.confirm ? "Pulsa otra vez: el sistema pedirá la contraseña" : root.blocked || root.row.h
                wrapMode: Text.Wrap
                color: root.confirm ? Theme.warm : Theme.muted
                font.family: root.rowId === "gp.lim" ? Theme.font.mono : Theme.font.sans
                font.pixelSize: 11
            }
            Text {
                Layout.fillWidth: true
                visible: root.warn !== ""
                text: root.warn
                wrapMode: Text.Wrap
                color: Theme.warm
                font.family: Theme.font.sans
                font.pixelSize: 11
                font.weight: Font.Bold
            }
        }

        // interruptor
        Item {
            visible: root.row.t === "sw"
            implicitWidth: 56
            implicitHeight: Theme.size.hit
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 22
                radius: 11
                color: root.value === true ? Theme.accent : Theme.alpha(Theme.overlay, 0.22)
                Rectangle {
                    y: 3
                    x: root.value === true ? 21 : 3
                    width: 16
                    height: 16
                    radius: 8
                    color: root.value === true ? Theme.accentFg : Theme.surface
                    Behavior on x { NumberAnimation { duration: Theme.anim.fast } }
                }
            }
            MouseArea {
                anchors.fill: parent
                enabled: !root.blocked
                cursorShape: Qt.PointingHandCursor
                onClicked: root.commit(!root.value)
            }
        }

        // opciones
        Flow {
            visible: root.row.t === "seg"
            Layout.maximumWidth: 330
            Layout.preferredWidth: Math.min(330, childrenRect.width || 330)
            spacing: 6
            layoutDirection: Qt.RightToLeft
            Repeater {
                model: root.row.t === "seg" ? Prefs.options(root.rowId).slice().reverse() : []
                delegate: RowButton {
                    required property var modelData
                    label: modelData[1]
                    on: root.value === modelData[0]
                    available: !root.blocked
                    onClicked: root.commit(modelData[0])
                }
            }
        }

        // deslizador
        ValueSlider {
            visible: root.row.t === "sl"
            Layout.preferredWidth: 250
            label: ""
            from: root.row.min ?? 0
            to: root.row.max ?? 100
            value: root.row.t === "sl" ? Number(root.value ?? 0) : 0
            display: value + (root.row.unit ?? "")
            available: !root.blocked
            onMoved: v => root.commit(v)
        }

        // atajo
        RowButton {
            visible: root.row.t === "key"
            implicitWidth: 170
            mono: true
            on: root.capturing
            available: !root.blocked
            label: root.capturing ? "Pulsa la combinación…" : (root.value || "sin atajo")
            onClicked: {
                root.mods = ({});
                root.capturing = !root.capturing;
                if (root.capturing)
                    catcher.forceActiveFocus();
            }
        }

        // acción
        RowButton {
            visible: root.row.t === "btn"
            label: root.row.b ?? ""
            available: !root.blocked
            onClicked: root.run(root.rowId)
        }

        RowButton {
            visible: root.changed
            icon: "restart"
            border.width: 0
            onClicked: Prefs.reset(root.rowId)
        }
    }

    // Mientras se captura, niri entrega también sus atajos a esta ventana.
    ShortcutInhibitor {
        window: root.QsWindow.window
        enabled: root.capturing
    }
    Item {
        id: catcher
        Keys.onShortcutOverride: event => event.accepted = root.capturing
        Keys.onPressed: event => {
            if (!root.capturing)
                return;
            event.accepted = true;
            if (event.key === Qt.Key_Escape) {
                root.capturing = false;
                return;
            }
            if (KeyNames.isModifier(event.key))
                return;
            const key = KeyNames.name(event.key);
            if (!key)
                return;
            const held = {Mod: event.modifiers & Qt.MetaModifier, Ctrl: event.modifiers & Qt.ControlModifier,
                Alt: event.modifiers & Qt.AltModifier, Shift: event.modifiers & Qt.ShiftModifier};
            const parts = ["Mod", "Ctrl", "Alt", "Shift"].filter(m => held[m] || root.mods[m]);
            root.capturing = false;
            root.commit(parts.concat(key).join("+"));
        }
    }

    RowLayout {
        visible: root.capturing
        Layout.fillWidth: true
        spacing: 6
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: "Si Super no llega, márcalo aquí. Esc cancela."
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
        Repeater {
            model: ["Mod", "Ctrl", "Alt", "Shift"]
            delegate: RowButton {
                required property string modelData
                label: modelData
                on: root.mods[modelData] === true
                onClicked: {
                    const next = Object.assign({}, root.mods);
                    next[modelData] = !next[modelData];
                    root.mods = next;
                    catcher.forceActiveFocus();
                }
            }
        }
    }
}
