// CityClock: hora civil de una zona (tzdata, sin desfases fijos).
// GNU date convierte el mismo instante a la zona pedida, una vez por minuto.

import QtQuick
import Quickshell.Io
import qs.services

Process {
    id: city
    required property string zone
    required property date now
    property date civil: new Date(NaN)
    readonly property string instant: "@" + Math.floor(now.getTime() / 60000) * 60
    readonly property string time: {
        if (isNaN(civil.getTime())) return "…";
        const hours = civil.getUTCHours();
        const minutes = String(civil.getUTCMinutes()).padStart(2, "0");
        return Config.general.clock24 ? String(hours).padStart(2, "0") + ":" + minutes
            : (hours % 12 || 12) + ":" + minutes + (hours < 12 ? "a" : "p");
    }

    environment: ({TZ: zone})
    function update() {
        if (!running) {
            command = ["date", "--date", instant, "+%Y %m %d %H %M"];
            running = true;
        }
    }
    Component.onCompleted: update()
    onInstantChanged: if (zone) update()
    stdout: StdioCollector {
        onStreamFinished: {
            const parts = text.trim().split(" ").map(Number);
            if (parts.length === 5)
                city.civil = new Date(Date.UTC(parts[0], parts[1] - 1, parts[2], parts[3], parts[4]));
        }
    }
}
