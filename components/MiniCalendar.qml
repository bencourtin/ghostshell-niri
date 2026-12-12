// MiniCalendar: el mes de `date`, empezando en lunes, con hoy resaltado.
// Los días del mes anterior/siguiente que completan las semanas van atenuados.

import QtQuick
import QtQuick.Layouts
import qs.services

GridLayout {
    id: root

    property date date: new Date()

    columns: 7
    rowSpacing: 3
    columnSpacing: 2

    // 35 o 42 celdas desde el lunes de la semana del día 1.
    readonly property var cells: {
        const y = date.getFullYear(), m = date.getMonth();
        const first = new Date(y, m, 1);
        const lead = (first.getDay() + 6) % 7;          // 0 = lunes
        const days = new Date(y, m + 1, 0).getDate();
        const total = lead + days > 35 ? 42 : 35;
        const out = [];
        for (let i = 0; i < total; i++) {
            const d = new Date(y, m, 1 - lead + i);
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === m,
                today: d.getMonth() === m && d.getDate() === date.getDate()
            });
        }
        return out;
    }

    Repeater {
        model: ["Lu", "Ma", "Mi", "Ju", "Vi", "Sá", "Do"]
        delegate: Text {
            required property string modelData
            Layout.preferredWidth: 30
            Layout.preferredHeight: 22
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: modelData
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }
    Repeater {
        model: root.cells
        delegate: Item {
            required property var modelData
            Layout.preferredWidth: 30
            Layout.preferredHeight: root.cells.length > 35 ? 23 : 27
            Rectangle {
                anchors.centerIn: parent
                width: 26
                height: 26
                radius: 13
                color: modelData.today ? Theme.accent : "transparent"
            }
            Text {
                anchors.centerIn: parent
                text: modelData.day
                color: modelData.today ? Theme.accentFg : (modelData.inMonth ? Theme.text : Theme.muted)
                opacity: modelData.inMonth ? 1 : 0.6
                font.family: Theme.font.sans
                font.pixelSize: 12
                font.weight: modelData.today ? Font.DemiBold : Font.Normal
            }
        }
    }
}
