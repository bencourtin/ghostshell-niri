// Toast: una tarjeta de aviso (notificaciones.dc.html).
//
//   [icono de la app + insignia]  ETIQUETA  app · hace 3 s        [x]
//                                 título
//                                 cuerpo
//                                 [acción] [acción]
//   ▔▔▔▔▔▔▔▔▔▔▔ barra de tiempo (se pausa con el puntero encima)

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services

Item {
    id: root

    required property int key
    readonly property var entry: Toasts.entries[key] ?? null
    property var n: null
    property string level: "info"
    Component.onCompleted: {
        n = entry?.n ?? null;
        level = entry?.level ?? "info";
        if (Theme.anim.scale >= 1)
            enter.start();
    }

    readonly property var info: Toasts.levels[level]
    readonly property color tint: Toasts.colorOf(level)
    readonly property real base: Config.general.notifSeconds
    readonly property int life: info.secs * 1000 * base / 5   // 0 = no se cierra
    readonly property bool hidden: level === "msg" && Prefs.value("nt.hide")
    readonly property var actions: n ? n.actions.filter(a => a.identifier !== "default").slice(0, 2) : []

    // Icono ORIGINAL de la app: desktop-entry, luego appIcon, luego la imagen
    // que trae el aviso. Si no hay ninguno, ficha de color con el del nivel.
    readonly property var icon: {
        if (!n)
            return {name: "", source: ""};
        DesktopEntries.applications.values.length;   // reevaluar cuando carguen
        const app = DesktopEntries.byId(n.desktopEntry) ?? DesktopEntries.heuristicLookup(n.desktopEntry || n.appName);
        for (const name of [app?.icon ?? "", n.appIcon ?? ""]) {
            if (!name)
                continue;
            const source = name.startsWith("/") ? "file://" + name : (name.includes("://") ? name : Quickshell.iconPath(name, true));
            if (source !== "")
                return {name: name, source: source};
        }
        return {name: "", source: n.image ?? ""};
    }

    property real now: Date.now()
    readonly property real born: Date.now()
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }

    implicitHeight: content.implicitHeight + 28

    Item {
        id: card
        width: root.width
        height: root.height

        RectangularShadow {
            anchors.fill: bg
            radius: bg.radius
            blur: 34
            color: Theme.alpha(root.tint, Theme.light ? 0.22 : 0.3)
        }
        Rectangle {
            id: bg
            anchors.fill: parent
            radius: 24
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.mix(root.tint, Theme.alpha(Theme.surface, 0.9), 0.24) }
                GradientStop { position: 0.65; color: Theme.alpha(Theme.surface, 0.9) }
            }
            border.width: 1
            border.color: Theme.alpha(root.tint, 0.55)
        }

        // Clic en la tarjeta: la acción por defecto de la app.
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                const n = root.n;
                Toasts.remove(root.key);
                if (n && n.tracked)
                    Notifs.activate(n);
            }
        }

        RowLayout {
            id: content
            x: 14
            y: 14
            width: parent.width - 20
            spacing: 12

            Item {
                Layout.preferredWidth: 52
                Layout.preferredHeight: 52
                Layout.alignment: Qt.AlignTop

                // Anillo que se expande en los críticos.
                Rectangle {
                    id: ring
                    anchors.centerIn: parent
                    width: 52
                    height: 52
                    radius: 17
                    color: "transparent"
                    border.width: 3
                    border.color: root.tint
                    visible: root.level === "crit" && Theme.anim.scale >= 1
                    ParallelAnimation {
                        running: ring.visible
                        loops: Animation.Infinite
                        NumberAnimation { target: ring; property: "scale"; from: 1; to: 1.55; duration: 1600; easing.type: Easing.OutCubic }
                        NumberAnimation { target: ring; property: "opacity"; from: 0.75; to: 0; duration: 1600; easing.type: Easing.OutCubic }
                    }
                }
                // Los iconos simbólicos (un solo color) van sobre blanco.
                Rectangle {
                    anchors.fill: parent
                    radius: 17
                    visible: root.icon.source === "" || root.icon.name.endsWith("-symbolic")
                    color: "white"
                    gradient: root.icon.source === "" ? fallback : null
                    Gradient {
                        id: fallback
                        GradientStop { position: 0; color: Qt.lighter(root.tint, 1.15) }
                        GradientStop { position: 1; color: Qt.darker(root.tint, 1.3) }
                    }
                }
                Icon {
                    anchors.centerIn: parent
                    visible: root.icon.source === ""
                    name: root.info.icon
                    size: 28
                    color: "white"
                }
                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: root.icon.name.endsWith("-symbolic") ? 10 : 0
                    radius: 17
                    color: "transparent"
                    visible: root.icon.source !== ""
                    Image {
                        anchors.fill: parent
                        source: root.icon.source
                        sourceSize: Qt.size(104, 104)
                        fillMode: Image.PreserveAspectFit
                    }
                }
                Rectangle {
                    x: 36
                    y: 36
                    width: 22
                    height: 22
                    radius: 11
                    color: root.tint
                    border.width: 2
                    border.color: Theme.surface
                    Icon {
                        anchors.centerIn: parent
                        name: root.info.icon
                        size: 12
                        color: "#0b1117"
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 3
                RowLayout {
                    spacing: 8
                    Rectangle {
                        Layout.preferredWidth: tag.implicitWidth + 16
                        Layout.preferredHeight: 18
                        radius: 9
                        color: Theme.alpha(root.tint, 0.24)
                        Text {
                            id: tag
                            anchors.centerIn: parent
                            text: root.info.tag
                            color: Theme.light ? Theme.text : root.tint
                            font.family: Theme.font.mono
                            font.pixelSize: 9
                            font.weight: Font.DemiBold
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: {
                            const s = Math.round((root.now - root.born) / 1000);
                            return (root.n?.appName || "Sistema") + " · " + (s < 2 ? "ahora" : s < 60 ? "hace " + s + " s" : "hace " + Math.floor(s / 60) + " min");
                        }
                        elide: Text.ElideRight
                        color: Theme.muted
                        font.family: Theme.font.mono
                        font.pixelSize: 10
                    }
                }
                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: root.n?.summary ?? ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    textFormat: Text.PlainText
                    text: root.hidden ? "Mensaje nuevo" : (root.n?.body ?? "")
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: Theme.muted
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
                RowLayout {
                    visible: root.actions.length > 0
                    Layout.topMargin: 9
                    spacing: 8
                    Repeater {
                        model: root.actions
                        delegate: Rectangle {
                            id: act
                            required property var modelData
                            required property int index
                            Layout.preferredWidth: Math.min(label.implicitWidth + 32, 130)
                            Layout.preferredHeight: 40
                            radius: 20
                            color: index === 0 ? root.tint : Theme.alpha(root.tint, area.containsMouse ? 0.26 : 0.14)
                            border.width: index === 0 ? 0 : 1
                            border.color: Theme.alpha(root.tint, 0.4)
                            scale: area.pressed ? 0.95 : 1
                            Text {
                                id: label
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.width - 24)
                                textFormat: Text.PlainText
                                text: act.modelData.text
                                elide: Text.ElideRight
                                color: act.index === 0 ? "#0b1117" : Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const action = act.modelData;
                                    Toasts.remove(root.key);
                                    action.invoke();
                                }
                            }
                        }
                    }
                }
            }

            RoundIconButton {
                Layout.alignment: Qt.AlignTop
                icon: "close"
                onClicked: Toasts.remove(root.key)
            }
        }

        // Barra de tiempo, recortada a la esquina de la tarjeta.
        ClippingRectangle {
            anchors.fill: parent
            radius: 24
            color: "transparent"
            Rectangle {
                id: bar
                property real remaining: 1
                anchors.bottom: parent.bottom
                width: parent.width * remaining
                height: 3
                color: root.tint
                NumberAnimation on remaining {
                    id: countdown
                    running: root.life > 0
                    paused: running && hover.hovered
                    from: 1
                    to: 0
                    duration: root.life
                    onFinished: Toasts.expire(root.key)
                }
            }
        }

        HoverHandler {
            id: hover
        }
    }

    // Entra desde la derecha con un pequeño rebote.
    ParallelAnimation {
        id: enter
        NumberAnimation { target: card; property: "x"; from: 44; to: 0; duration: 500; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
        NumberAnimation { target: card; property: "scale"; from: 0.93; to: 1; duration: 500; easing.type: Easing.OutBack }
        NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 250 }
    }
}
