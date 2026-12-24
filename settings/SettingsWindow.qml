import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// SettingsWindow: contenido de la ventana de Ajustes (960×744 en el mockup).
//
//   navegación (206 px)   buscador y secciones agrupadas (SettingsSchema.js)
//   contenido             título + página con scroll
//
// Se muestra en la capa de paneles (PanelLayer, kind "settings"): Esc o clic
// fuera cierran. Cuenta es la página de entrada.

RowLayout {
    id: root
    spacing: 0

    readonly property var sections: Prefs.sections
    property string query: ""
    // Páginas propias (sin esquema): lo que la búsqueda puede encontrar en ellas.
    readonly property var pageTerms: ({
            home: "cuenta usuario avatar", general: "idioma formato de hora iniciar avisos",
            weather: "clima ciudad unidades temperatura viento presión celsius fahrenheit secciones aire sol luna actualizar",
            wall: "fondo de pantalla wallpaper rotación", theme: "tema claro oscuro color contraste aplicar tema a spotify obsidian nautilus zed",
            bar: "clima animado intensidad de efectos opacidad desenfoque posición de la barra orden de islas fecha bandeja", screen: "salida y entrada de audio escala luz nocturna bloquear suspender",
            store: "almacenamiento discos modelos", env: "perfiles entornos servicios procesos docker", net: "red puertos conexiones dispositivos electrónica wifi bluetooth",
            ai: "chat ia proveedor modelo herramientas historial", adv: "animaciones avanzado registros recargar exportar"
        })
    readonly property var results: {
        const q = query.trim().toLowerCase();
        if (!q)
            return [];
        const found = [];
        for (const section of sections) {
            const data = Prefs.rich[section.id];
            if (data) {
                for (const g of data.groups)
                    for (const r of g.rows)
                        if ((r.l + " " + (r.h || "") + " " + g.name + " " + section.name).toLowerCase().includes(q))
                            found.push({name: r.l, section: section.id, where: section.name, icon: r.i});
            } else if ((section.name + " " + (pageTerms[section.id] || "")).toLowerCase().includes(q)) {
                found.push({name: section.name, section: section.id, where: "Sección", icon: section.icon});
            }
        }
        return found.slice(0, 14);
    }
    // Saltar a un resultado: la sección, y dentro de ella la fila.
    property string target: ""
    function go(result: var) {
        target = result.name;
        query = "";
        search.text = "";
        Panels.settingsSection = result.section;
        jump.restart();
    }
    function findRow(item: var): var {
        if (item.row !== undefined && item.row.l === target)
            return item;
        for (const child of item.children) {
            const hit = findRow(child);
            if (hit)
                return hit;
        }
        return null;
    }
    Timer {
        id: jump
        interval: 60
        onTriggered: {
            const row = page.item ? root.findRow(page.item) : null;
            if (row)
                scroller.contentY = Math.max(0, Math.min(scroller.contentHeight - scroller.height, row.mapToItem(page, 0, 0).y - 60));
        }
    }
    // La sección vive en Panels: así el IPC puede abrir una concreta.
    readonly property string section: Panels.settingsSection
    onSectionChanged: scroller.contentY = 0

    // ---------- navegación ----------
    Rectangle {
        Layout.preferredWidth: 206
        Layout.fillHeight: true
        color: "transparent"
        Rectangle {
            anchors.right: parent.right
            width: 1
            height: parent.height
            color: Theme.alpha(Theme.overlay, 0.10)
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            anchors.topMargin: 14
            spacing: 6
            Text {
                Layout.leftMargin: 12
                text: "Ajustes"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Theme.size.hit
                radius: 22
                color: Theme.alpha(Theme.overlay, 0.06)
                border.width: 1
                border.color: search.activeFocus ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
                TextInput {
                    id: search
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                    onTextChanged: root.query = text
                    // Esc borra la búsqueda antes de cerrar la ventana.
                    Keys.onEscapePressed: event => {
                        if (text !== "")
                            text = "";
                        else
                            event.accepted = false;
                    }
                    onAccepted: if (root.results.length)
                        root.go(root.results[0])
                }
                Text {
                    visible: search.text === ""
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Buscar ajuste…"
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 13
                }
            }
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentHeight: nav.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: nav
                    width: parent.width
                    spacing: 2
                    Repeater {
                        model: root.sections
                        delegate: ColumnLayout {
                            id: navItem
                            required property var modelData
                            required property int index
                            readonly property bool on: root.section === modelData.id
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                visible: navItem.index === 0 || root.sections[navItem.index - 1].group !== navItem.modelData.group
                                Layout.leftMargin: 12
                                Layout.topMargin: 8
                                text: navItem.modelData.group.toUpperCase()
                                color: Theme.muted
                                font.family: Theme.font.sans
                                font.pixelSize: 10
                                font.weight: Font.Bold
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: Theme.size.hit
                                radius: 22
                                color: navItem.on ? Theme.alpha(Theme.accent, 0.2) : Theme.alpha(Theme.overlay, nm.containsMouse ? 0.08 : 0)
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.anim.fast
                                    }
                                }
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: 14
                                    spacing: 10
                                    Icon {
                                        name: navItem.modelData.icon
                                        size: 17
                                        color: navItem.on ? Theme.accent : Theme.text
                                    }
                                    Text {
                                        text: navItem.modelData.name
                                        color: navItem.on ? Theme.accent : Theme.text
                                        font.family: Theme.font.sans
                                        font.pixelSize: Theme.font.body
                                        font.weight: Font.Medium
                                    }
                                }
                                MouseArea {
                                    id: nm
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        search.text = "";
                                        Panels.settingsSection = navItem.modelData.id;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- contenido ----------
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.rightMargin: 8
            Layout.topMargin: 8
            Text {
                Layout.fillWidth: true
                text: root.query ? "Coincidencias" : root.sections.find(s => s.id === root.section).name
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 18
                font.weight: Font.Bold
            }
            RoundIconButton {
                icon: "close"
                tooltip: "Cerrar ajustes"
                onClicked: Panels.close()
            }
        }

        // ---------- resultados de la búsqueda ----------
        ColumnLayout {
            visible: root.query !== ""
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            spacing: 2
            Repeater {
                model: root.results
                delegate: Rectangle {
                    id: hit
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: 14
                    color: Theme.alpha(Theme.overlay, hm.containsMouse ? 0.08 : 0)
                    Icon {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        name: hit.modelData.icon
                        color: Theme.accent
                    }
                    Text {
                        x: 44
                        anchors.verticalCenter: parent.verticalCenter
                        text: hit.modelData.name
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: hit.modelData.where
                        color: Theme.muted
                        font.family: Theme.font.sans
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: hm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.go(hit.modelData)
                    }
                }
            }
            Text {
                visible: root.results.length === 0
                text: "Nada coincide con esa búsqueda."
                color: Theme.muted
                font.family: Theme.font.sans
                font.pixelSize: 13
            }
            Item {
                Layout.fillHeight: true
            }
        }

        Flickable {
            id: scroller
            visible: root.query === ""
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: page.implicitHeight + 26
            boundsBehavior: Flickable.StopAtBounds

            Loader {
                id: page
                x: 18
                y: 8
                width: scroller.width - 36
                sourceComponent: root.section === "launcher" ? launcherC : Prefs.rich[root.section] ? richC : ({
                        home: homeC,
                        general: generalC,
                        wall: wallC,
                        theme: themeC,
                        store: storeC,
                        env: envC,
                        net: netC,
                        bar: barC,
                        ai: aiC,
                        screen: screenC,
                        adv: advC,
                        weather: weatherC
                    })[root.section]
                onLoaded: {
                    scroller.contentY = 0;
                    item.opacity = 0;
                    fade.restart();
                }
            }
        }
    }

    NumberAnimation {
        id: fade
        target: page.item
        property: "opacity"
        to: 1
        duration: Theme.anim.enter
        easing.type: Easing.OutCubic
    }

    Component {
        id: richC
        PageRich {
            section: root.section
        }
    }
    Component {
        id: weatherC
        PageWeather {}
    }
    Component {
        id: launcherC
        PageLauncher {}
    }
    Component {
        id: homeC
        PageAccount {
            onGo: s => Panels.settingsSection = s
        }
    }
    Component {
        id: generalC
        PageGeneral {}
    }
    Component {
        id: wallC
        PageWallpaper {}
    }
    Component {
        id: themeC
        PageTheme {}
    }
    Component {
        id: storeC
        PageStorage {}
    }
    Component {
        id: envC
        PageEnv {}
    }
    Component {
        id: netC
        PageNet {}
    }
    Component {
        id: barC
        PageBar {}
    }
    Component {
        id: aiC
        PageAi {}
    }
    Component {
        id: screenC
        PageScreen {}
    }
    Component {
        id: advC
        PageAdvanced {}
    }
}
