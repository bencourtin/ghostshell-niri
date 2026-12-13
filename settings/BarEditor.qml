// BarEditor: las islas a cada lado de la central, como el mockup.
//
// Cada isla se mueve con ◀ ▶ (al pasar el borde de una zona salta a la otra),
// arrastrando su nombre, o se quita con ×. La de sistema no se puede quitar
// (ahí están Ajustes y el apagado). La central queda siempre en el medio.
//
// Se guarda en Config.bar.order: [izquierda..., "center", derecha...].

import QtQuick
import QtQuick.Layouts
import qs.services

ColumnLayout {
    id: root
    spacing: 8

    readonly property var names: ({windows: "Ventanas", apps: "Apps", tray: "Bandeja", system: "Sistema"})
    readonly property var leftIds: Config.barOrder.slice(0, Config.barOrder.indexOf("center"))
    readonly property var rightIds: Config.barOrder.slice(Config.barOrder.indexOf("center") + 1)
    readonly property var spare: Object.keys(names).filter(id => !Config.barOrder.includes(id))

    function zoneOf(id: string): string {
        return leftIds.includes(id) ? "left" : (rightIds.includes(id) ? "right" : "");
    }
    // Poner `id` en la zona, en la posición dada (al final si no se indica).
    function move(id: string, zone: string, index: int) {
        const next = {left: leftIds.filter(x => x !== id), right: rightIds.filter(x => x !== id)};
        const at = index < 0 ? next[zone].length : index;
        next[zone].splice(at, 0, id);
        Config.bar.order = [...next.left, "center", ...next.right];
    }
    function step(id: string, delta: int) {
        const zone = zoneOf(id);
        const list = zone === "left" ? leftIds : rightIds;
        const to = list.indexOf(id) + delta;
        if (to >= 0 && to < list.length)
            move(id, zone, to);
        else if (zone === "left" && delta > 0)
            move(id, "right", 0);
        else if (zone === "right" && delta < 0)
            move(id, "left", -1);
    }
    function remove(id: string) {
        if (id !== "system")
            Config.bar.order = Config.barOrder.filter(x => x !== id);
    }
    function add(id: string) {
        move(id, id === "windows" || id === "apps" ? "left" : "right", -1);
    }
    // Soltar un arrastre en `point` (coordenadas de este editor).
    function drop(id: string, point: point) {
        for (const zone of [leftZone, rightZone]) {
            const local = root.mapToItem(zone, point.x, point.y);
            if (!zone.contains(local))
                continue;
            // Posición: cuántas fichas quedan antes del punto de soltado.
            let index = 0;
            for (const chip of zone.chips()) {
                if (chip.modelData === id)
                    continue;
                const center = chip.mapToItem(zone, chip.width / 2, chip.height / 2);
                if (center.y < local.y - chip.height / 2 || (Math.abs(center.y - local.y) <= chip.height / 2 && center.x < local.x))
                    index++;
            }
            move(id, zone.side, index);
            return;
        }
    }

    component ChipButton: Item {
        id: button
        property string label
        signal clicked
        width: 30
        height: 44
        Text {
            anchors.centerIn: parent
            text: button.label
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 12
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    component Zone: RowLayout {
        id: zone
        property string side
        property string title
        property var ids
        function chips(): var {
            return Array.from(flow.children).filter(c => c.modelData !== undefined);
        }
        spacing: 10
        Text {
            Layout.preferredWidth: 74
            text: zone.title
            color: Theme.text
            font.family: Theme.font.sans
            font.pixelSize: 13
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(52, flow.implicitHeight + 8)
            radius: 14
            color: "transparent"
            border.width: 1
            border.color: Theme.alpha(Theme.overlay, 0.28)
            Flow {
                id: flow
                x: 4
                y: 4
                width: parent.width - 8
                spacing: 6
                Repeater {
                    model: zone.ids
                    delegate: Rectangle {
                        id: chip
                        required property string modelData
                        property real dx: 0
                        property real dy: 0
                        width: content.width
                        height: 44
                        radius: 12
                        color: Theme.alpha(Theme.accent, drag.pressed ? 0.35 : 0.2)
                        z: drag.pressed ? 1 : 0
                        transform: Translate { x: chip.dx; y: chip.dy }
                        Row {
                            id: content
                            ChipButton { label: "◀"; onClicked: root.step(chip.modelData, -1) }
                            Text {
                                height: 44
                                leftPadding: 2
                                rightPadding: 2
                                verticalAlignment: Text.AlignVCenter
                                text: root.names[chip.modelData] ?? chip.modelData
                                color: Theme.text
                                font.family: Theme.font.sans
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                MouseArea {
                                    id: drag
                                    anchors.fill: parent
                                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                    preventStealing: true
                                    property point start
                                    onPressed: mouse => start = mapToItem(root, mouse.x, mouse.y)
                                    onPositionChanged: mouse => {
                                        const p = mapToItem(root, mouse.x, mouse.y);
                                        chip.dx = p.x - start.x;
                                        chip.dy = p.y - start.y;
                                    }
                                    onReleased: mouse => {
                                        const p = mapToItem(root, mouse.x, mouse.y);
                                        const moved = Math.abs(chip.dx) + Math.abs(chip.dy) > 8;
                                        chip.dx = 0;
                                        chip.dy = 0;
                                        if (moved)
                                            root.drop(chip.modelData, p);
                                    }
                                    onCanceled: { chip.dx = 0; chip.dy = 0; }
                                }
                            }
                            ChipButton { label: "▶"; onClicked: root.step(chip.modelData, 1) }
                            ChipButton {
                                visible: chip.modelData !== "system"
                                label: "×"
                                onClicked: root.remove(chip.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    Zone {
        id: leftZone
        Layout.fillWidth: true
        side: "left"
        title: Config.verticalBar ? "Arriba" : "Izquierda"
        ids: root.leftIds
    }
    Zone {
        id: rightZone
        Layout.fillWidth: true
        side: "right"
        title: Config.verticalBar ? "Abajo" : "Derecha"
        ids: root.rightIds
    }
    Flow {
        Layout.fillWidth: true
        spacing: 6
        visible: root.spare.length > 0
        Repeater {
            model: root.spare
            delegate: Rectangle {
                id: extra
                required property string modelData
                width: label.implicitWidth + 28
                height: 44
                radius: 14
                color: "transparent"
                border.width: 1
                border.color: Theme.alpha(Theme.overlay, 0.22)
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: "+ " + root.names[extra.modelData]
                    color: Theme.text
                    font.family: Theme.font.sans
                    font.pixelSize: 12
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.add(extra.modelData)
                }
            }
        }
    }
}
