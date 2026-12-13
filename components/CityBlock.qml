// CityBlock: nombre, hora y fecha de una ciudad (reloj vertical del Resumen).
// `city` es un CityClock.

import QtQuick
import qs.services

Column {
    id: root
    required property string label
    required property var city
    spacing: 1

    // La fecha civil de la ciudad, sin que la zona local la mueva.
    readonly property date day: isNaN(city.civil.getTime()) ? new Date(NaN)
        : new Date(city.civil.getUTCFullYear(), city.civil.getUTCMonth(), city.civil.getUTCDate(), 12)

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.label
        color: Theme.muted
        font.family: Theme.font.cjk
        font.pixelSize: 11
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.city.time
        color: Theme.text
        font.family: Theme.font.mono
        font.pixelSize: 19
        font.weight: Font.Bold
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: {
            if (isNaN(root.day.getTime()))
                return "";
            const t = Qt.locale("es_ES").toString(root.day, "ddd d").replace(".", "");
            return t.charAt(0).toUpperCase() + t.slice(1);
        }
        color: Theme.muted
        font.family: Theme.font.sans
        font.pixelSize: 11
    }
}
