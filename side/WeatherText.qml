// WeatherText: texto pequeño de los paneles del clima. `mono` para cifras.

import QtQuick
import qs.services

Text {
    property bool mono: false
    textFormat: Text.PlainText
    color: Theme.muted
    font.family: mono ? Theme.font.mono : Theme.font.sans
    font.pixelSize: 11
}
