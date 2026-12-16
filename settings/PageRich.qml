import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components
import "Keys.js" as KeyNames

// PageRich: cualquiera de las secciones descritas en SettingsSchema.js.
//
//   cabecera   intro, "N modificados", Restablecer sección
//   cambios    solo en secciones que escriben en niri: ver diff, aplicar, volver
//   grupos     filas (SettingRow)

ColumnLayout {
    id: root
    spacing: 12

    property string section
    property bool showDiff: false
    property string note: ""

    readonly property var schema: Prefs.rich[section] ?? ({intro: "", groups: []})
    readonly property var ids: schema.groups.reduce((all, g) => all.concat(g.rows.map(r => r.id)), [])
    readonly property int changedCount: ids.filter(id => Prefs.changed(id)).length
    readonly property bool usesNiri: ["win", "input", "keys", "start"].includes(section)

    onSectionChanged: {
        showDiff = false;
        note = "";
        NiriSettings.message = "";
    }
    Component.onCompleted: {
        Prefs.probe();
        NiriSettings.message = "";
        NiriSettings.refresh();
    }

    // ---------- conflictos de atajos ----------
    // Combinación -> nombres de quienes la usan (filas y el resto de tu config).
    readonly property var owners: {
        const out = {};
        const add = (combo, name) => {
            const k = KeyNames.canon(combo);
            out[k] = (out[k] ?? []).concat(name);
        };
        const base = NiriSettings.base;
        const rowKeys = Object.values(base.keys).filter(k => k).map(KeyNames.canon);
        for (const id of Object.keys(base.keys)) {
            const combo = NiriSettings.key(id);
            if (combo && Prefs.rows[id])
                add(combo, Prefs.rows[id].l);
        }
        for (const b of base.binds)
            if (!rowKeys.includes(KeyNames.canon(b.key)))
                add(b.key, b.title);
        return out;
    }
    function warning(id: string): string {
        if (!Prefs.isKey(id))
            return "";
        const combo = NiriSettings.key(id);
        if (!combo)
            return "";
        const others = (owners[KeyNames.canon(combo)] ?? []).filter(n => n !== Prefs.rows[id].l);
        if (others.length)
            return "Ya lo usa «" + others.join("», «") + "»";
        if ((id === "k.quit" || id === "k.launch") && combo !== NiriSettings.base.keys[id])
            return id === "k.quit" ? "Es tu atajo para salir de niri: recuerda el nuevo" : "Es tu atajo para abrir el menú del shell: recuerda el nuevo";
        return "";
    }
    readonly property bool conflicted: Object.values(owners).some(n => n.length > 1)

    // ---------- acciones ----------
    function run(id: string) {
        const config = Quickshell.env("HOME") + "/.config/niri/config.kdl";
        switch (id) {
        case "hi.clr":
            Notifs.clear();
            note = "Historial borrado";
            break;
        case "fo.start":
            Focus.start();
            note = Focus.active ? "Enfoque en marcha: está en la isla" : "El enfoque está desactivado";
            break;
        case "hsk.deck":
            Quickshell.execDetached([Config.dashboard.editor, Hsk.deckPath]);
            note = "Mazo abierto en " + Config.dashboard.editor;
            break;
        case "pj.unhide":
            Config.prefs = Object.assign({}, Config.prefs, {"pj.hidden": []});
            note = "Los repos ocultos vuelven a mostrarse";
            break;
        case "nh.open":
            Panels.open("history", Panels.output);
            break;
        case "st.file":
        case "win.rules":
            Quickshell.execDetached([Config.dashboard.editor, config]);
            note = "Abierto en " + Config.dashboard.editor;
            break;
        case "win.val":
            validate.running = true;
            break;
        case "win.diff":
            showDiff = true;
            NiriSettings.check();
            break;
        case "k.reset":
            NiriSettings.resetKeys();
            note = "Atajos restablecidos (falta aplicar si ya estaban aplicados)";
            break;
        case "ime.open":
            Quickshell.execDetached(["fcitx5-configtool"]);
            break;
        case "gp.cmd":
            Quickshell.clipboardText = Prefs.gpuCommand;
            note = Prefs.gpuCommand ? "Copiado: " + Prefs.gpuCommand : "No hay GPU NVIDIA";
            break;
        }
    }
    Validator {
        id: validate
        onFinished: ok => root.note = ok ? "niri validate: correcto" : "niri validate: hay errores (ver en una terminal)"
    }

    Section {
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: root.schema.intro
                    wrapMode: Text.Wrap
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
                Text {
                    visible: root.note !== ""
                    Layout.fillWidth: true
                    text: root.note
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: Theme.accent
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
            Text {
                visible: root.changedCount > 0
                text: root.changedCount + (root.changedCount === 1 ? " modificado" : " modificados")
                color: Theme.accent
                font.family: Theme.font.mono
                font.pixelSize: 11
            }
            RowButton {
                visible: root.changedCount > 0
                label: "Restablecer sección"
                onClicked: {
                    for (const id of root.ids)
                        Prefs.reset(id);
                }
            }
        }
    }

    // ---------- cambios pendientes de niri ----------
    Section {
        visible: root.usesNiri && (NiriSettings.plan.pending || NiriSettings.message !== "" || root.showDiff || NiriSettings.base.canRollback)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: !NiriSettings.plan.ok ? NiriSettings.plan.message
                    : NiriSettings.plan.pending ? "Hay cambios sin aplicar a niri"
                    : NiriSettings.message || "niri está al día"
                textFormat: Text.PlainText
                color: !NiriSettings.plan.ok || NiriSettings.plan.pending ? Theme.warm : Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            RowButton {
                visible: NiriSettings.plan.pending && NiriSettings.plan.ok
                label: root.showDiff ? "Ocultar diff" : "Ver diff"
                onClicked: root.showDiff = !root.showDiff
            }
            // Aplicar solo aparece con el diff a la vista.
            RowButton {
                visible: root.showDiff && NiriSettings.plan.pending && NiriSettings.plan.ok
                on: true
                available: !root.conflicted && !NiriSettings.busy
                label: "Aplicar"
                onClicked: {
                    root.showDiff = false;
                    NiriSettings.apply();
                }
            }
            RowButton {
                visible: NiriSettings.base.canRollback && !NiriSettings.plan.pending
                label: "Restaurar anterior"
                onClicked: NiriSettings.rollback()
            }
        }
        Rectangle {
            visible: root.showDiff && NiriSettings.plan.diff !== ""
            Layout.fillWidth: true
            implicitHeight: Math.min(240, diffText.implicitHeight + 16)
            radius: 12
            color: Theme.alpha(Theme.overlay, 0.07)
            Flickable {
                anchors.fill: parent
                anchors.margins: 8
                clip: true
                contentHeight: diffText.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                Text {
                    id: diffText
                    width: parent.width
                    text: NiriSettings.plan.diff
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    color: Theme.text
                    font.family: Theme.font.mono
                    font.pixelSize: 11
                }
            }
        }
    }

    Repeater {
        model: root.schema.groups
        delegate: Section {
            id: group
            required property var modelData
            RowLayout {
                spacing: 8
                Icon {
                    name: group.modelData.icon
                    color: Theme.accent
                }
                Text {
                    text: group.modelData.name
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
            }
            Repeater {
                model: group.modelData.rows
                delegate: SettingRow {
                    required property var modelData
                    rowId: modelData.id
                    warn: root.warning(modelData.id)
                    onRun: id => root.run(id)
                }
            }
        }
    }
}
