import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// PageLauncher: Ajustes > Lanzador. Los interruptores de cada modo salen del
// esquema (PageRich); aquí van las listas: carpetas, apps excluidas y sesiones.

ColumnLayout {
    id: root
    spacing: 12

    PageRich {
        Layout.fillWidth: true
        section: "launcher"
    }

    component Caption: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Theme.muted
        font.family: Theme.font.sans
        font.pixelSize: 11
    }

    // Una lista editable, una cosa por línea. Se guarda al salir del campo.
    component Lines: ColumnLayout {
        id: lines
        property string label
        property string hint
        property var value: []
        signal save(var list)
        Layout.fillWidth: true
        spacing: 4
        function commit() {
            const list = edit.text.split("\n").map(l => l.trim()).filter(Boolean);
            if (JSON.stringify(list) !== JSON.stringify(Array.from(value)))
                save(list);
        }
        Text {
            visible: lines.label !== ""
            text: lines.label
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
            font.bold: true
        }
        Caption { visible: lines.hint !== ""; text: lines.hint }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(44, edit.implicitHeight + 24)
            radius: 12
            color: Theme.alpha(Theme.overlay, 0.07)
            border.width: edit.activeFocus ? 2 : 1
            border.color: edit.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
            TextEdit {
                id: edit
                anchors.fill: parent
                anchors.margins: 12
                text: Array.from(lines.value).join("\n")
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                color: Theme.text
                selectionColor: Theme.alpha(Theme.accent, 0.4)
                font.family: Theme.font.mono
                font.pixelSize: 12
                onActiveFocusChanged: if (!activeFocus) lines.commit()
                Component.onDestruction: lines.commit()
            }
        }
    }

    Section {
        title: "Dónde buscar"
        Lines {
            label: "Carpetas de archivos"
            hint: "Para f y Todo. Una por línea; ~ es tu carpeta personal. Lo oculto no se busca."
            value: Config.launcher.folders
            onSave: list => Config.launcher.folders = list
        }
        Lines {
            label: "Carpetas de proyectos"
            hint: "Para @: se buscan carpetas con .git, hasta dos niveles."
            value: Config.launcher.projects
            onSave: list => Config.launcher.projects = list
        }
        Lines {
            label: "Apps que no se guardan al copiar"
            hint: "Parte del identificador de la app. Se mira la ventana con foco en el momento de copiar."
            value: Config.launcher.clipSkip
            onSave: list => Config.launcher.clipSkip = list
        }
    }

    // ---------- sesiones ----------
    function patch(i: int, change: var) {
        Config.launcher.sessions = Sessions.list.map((s, n) => n === i ? Object.assign({}, s, change) : s);
    }
    function fresh(name: string, from: var): var {
        return Object.assign({profile: "", focus: false, dnd: false, game: false, replay: false, apps: []}, from, {id: "s" + Date.now().toString(36), name: name});
    }

    Section {
        title: "Sesiones de trabajo"
        Caption { text: "Cada app en una línea: escritorio (opcional) y orden, por ejemplo «1 zed ~/proyecto». Se abren al iniciar la sesión desde @." }
        Repeater {
            // Por número: editar una no reconstruye las demás ni quita el foco.
            model: Sessions.list.length
            delegate: Rectangle {
                id: item
                required property int index
                readonly property var s: Sessions.list[index] ?? ({name: "", apps: []})
                property bool sure: false
                Layout.fillWidth: true
                implicitHeight: body.implicitHeight + 24
                radius: 14
                color: Theme.alpha(Theme.overlay, 0.05)
                Timer { id: forget; interval: 4000; onTriggered: item.sure = false }
                ColumnLayout {
                    id: body
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Icon { name: "layers"; color: Theme.accent }
                        TextInput {
                            Layout.fillWidth: true
                            text: item.s.name
                            maximumLength: 60
                            clip: true
                            color: Theme.text
                            font.family: Theme.font.sans
                            font.pixelSize: 14
                            font.bold: true
                            onEditingFinished: if (text.trim() && text !== item.s.name) root.patch(item.index, {name: text.trim()})
                        }
                        RowButton {
                            label: "Duplicar"
                            onClicked: Config.launcher.sessions = Sessions.list.concat([root.fresh(item.s.name + " (copia)", item.s)])
                        }
                        RowButton {
                            label: item.sure ? "¿Quitar?" : "Quitar"
                            on: item.sure
                            onClicked: {
                                if (!item.sure) {
                                    item.sure = true;
                                    forget.restart();
                                    return;
                                }
                                item.sure = false;
                                Config.launcher.sessions = Sessions.list.filter((s, n) => n !== item.index);
                            }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        RowButton { label: "Sin perfil"; on: !item.s.profile; onClicked: root.patch(item.index, {profile: ""}) }
                        Repeater {
                            model: Profiles.list
                            delegate: RowButton {
                                required property var modelData
                                label: modelData.name
                                on: item.s.profile === modelData.id
                                onClicked: root.patch(item.index, {profile: modelData.id})
                            }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [["focus", "Enfoque"], ["dnd", "No molestar"], ["game", "Modo juego"], ["replay", "Repetición"]]
                            delegate: RowButton {
                                required property var modelData
                                label: modelData[1]
                                on: item.s[modelData[0]] === true
                                onClicked: root.patch(item.index, {[modelData[0]]: !on})
                            }
                        }
                    }
                    Caption { visible: item.s.focus === true && !Focus.enabled; text: "El enfoque está apagado en Ajustes > Estudio y enfoque: no empezará."; color: Theme.warm }
                    Lines {
                        value: item.s.apps ?? []
                        onSave: list => root.patch(item.index, {apps: list})
                    }
                }
            }
        }
        RowButton {
            label: "Nueva sesión"
            onClicked: Config.launcher.sessions = Sessions.list.concat([root.fresh("Sesión nueva", {})])
        }
    }
}
