import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// SettingsWindow: contenido de la ventana de Ajustes (960×744 en el mockup).
//
//   navegación (190 px)   Cuenta · General · Fondo · Tema · Almacenamiento ·
//                         Entornos y procesos · Red y puertos ·
//                         Barra e islas · Chat IA · Pantalla y audio · Avanzado
//   contenido             título + página con scroll
//
// Se muestra en la capa de paneles (PanelLayer, kind "settings"): Esc o clic
// fuera cierran. Cuenta es la página de entrada.

RowLayout {
    id: root
    spacing: 0

    readonly property var sections: [["home", "Cuenta"], ["general", "General"], ["wall", "Fondo"], ["theme", "Tema"], ["store", "Almacenamiento"], ["env", "Entornos y procesos"], ["net", "Red y puertos"], ["bar", "Barra e islas"], ["ai", "Chat IA"], ["screen", "Pantalla y audio"], ["adv", "Avanzado"]]
    // La sección vive en Panels: así el IPC puede abrir una concreta.
    readonly property string section: Panels.settingsSection

    // ---------- navegación ----------
    Rectangle {
        Layout.preferredWidth: 190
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
            spacing: 4
            Text {
                Layout.leftMargin: 12
                Layout.topMargin: 4
                Layout.bottomMargin: 12
                text: "Ajustes"
                color: Theme.text
                font.family: Theme.font.sans
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Repeater {
                model: root.sections
                delegate: Rectangle {
                    id: navItem
                    required property var modelData
                    readonly property bool on: root.section === modelData[0]
                    Layout.fillWidth: true
                    implicitHeight: Theme.size.hit
                    radius: 22
                    color: on ? Theme.alpha(Theme.accent, 0.2) : Theme.alpha(Theme.overlay, nm.containsMouse ? 0.08 : 0)
                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.anim.fast
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 14
                        text: navItem.modelData[1]
                        color: navItem.on ? Theme.accent : Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: Theme.font.body
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        id: nm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Panels.settingsSection = navItem.modelData[0]
                    }
                }
            }
            Item {
                Layout.fillHeight: true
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
                text: root.sections.find(s => s[0] === root.section)[1]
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

        Flickable {
            id: scroller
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
                sourceComponent: ({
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
                        adv: advC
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
