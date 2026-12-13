// DashDev: pestaña Dev del dashboard (tarjetas elegidas por el usuario):
//   git de los repos de Config.dashboard.repos · GPU · contenedores Docker ·
//   puertos serie · modelos de Ollama cargados
// Cada fila: etiqueta en mono a la izquierda, estado a la derecha (acento si
// está "vivo"). Lo que no responde lo dice, en vez de inventar datos.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Flickable {
    id: root
    clip: true
    contentHeight: col.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    // Consultar git/docker/ollama solo mientras esta pestaña existe.
    Component.onCompleted: DevInfo.watching = true
    Component.onDestruction: DevInfo.watching = false

    readonly property var rows: {
        const r = [];
        for (const g of DevInfo.repos)
            r.push(g.ok ? [`git · ${g.name} (${g.branch})`, g.changes === 0 ? "limpio" : g.changes + (g.changes === 1 ? " cambio" : " cambios"), g.changes > 0]
                : [`git · ${g.name}`, "no es un repo", false]);
        const gpu = SysStats.gpu;
        r.push([gpu ? "gpu · " + gpu.name : "gpu", gpu ? `${gpu.util}% · ${(gpu.memUsed / 1024).toFixed(1)}/${(gpu.memTotal / 1024).toFixed(0)} GB · ${gpu.temp}°C` : "—", false]);
        if (!DevInfo.dockerOk)
            r.push(["docker", "no responde", false]);
        else if (DevInfo.containers.length === 0)
            r.push(["docker", "sin contenedores", false]);
        else
            for (const c of DevInfo.containers)
                r.push([c.name + (c.port ? " · " + c.port : ""), c.status, true]);
        if (DevInfo.serial.length === 0)
            r.push(["puertos serie", "ninguno", false]);
        else
            for (const d of DevInfo.serial)
                r.push([d, DevInfo.serialInfo[d] || "conectado", true]);
        if (!DevInfo.ollama.running)
            r.push(["ollama", "no responde", false]);
        else if (DevInfo.ollama.models.length === 0)
            r.push(["ollama", "sin modelos cargados", false]);
        else
            for (const m of DevInfo.ollama.models)
                r.push(["ollama · " + m.name, m.vram.toFixed(1) + " GB VRAM", true]);
        return r;
    }

    ColumnLayout {
        id: col
        width: root.width
        spacing: 8

        Repeater {
            model: root.rows
            delegate: Card {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 44
                radius: 12
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 12
                    Text {
                        Layout.fillWidth: true
                        text: modelData[0]
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font.mono
                        font.pixelSize: 12
                    }
                    Text {
                        text: modelData[1]
                        color: modelData[2] ? Theme.accent : Theme.muted
                        font.family: Theme.font.mono
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
