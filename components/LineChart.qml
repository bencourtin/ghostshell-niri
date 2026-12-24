import QtQuick
import qs.services

// LineChart: una o más líneas sobre el mismo eje (las curvas del clima).
//
// Cada serie es una lista de números (null = sin dato, se salta). Los puntos
// se reparten en el centro de N columnas iguales, para alinearse con la fila
// de valores de arriba. La escala vertical es común a todas las series.
//   LineChart { series: [[21, 23, 25], [12, 11, 12]]; colors: [Theme.warm, Theme.accent] }

Canvas {
    id: root

    property var series: []
    property var colors: []
    property real lineWidth: 2
    property bool dots: true
    property real fill: 0       // opacidad del relleno bajo la línea (0 = sin relleno)

    onSeriesChanged: requestPaint()
    onColorsChanged: requestPaint()
    onWidthChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const all = [];
        for (const s of series)
            if (s)
                for (const v of s)
                    if (v !== null && v !== undefined)
                        all.push(v);
        if (all.length === 0)
            return;
        const lo = Math.min(...all), hi = Math.max(...all);
        const span = hi - lo || 1;
        const pad = 6;
        series.forEach((s, k) => {
            if (!s || s.length === 0)
                return;
            const n = s.length;
            const colW = width / n;
            ctx.strokeStyle = String(colors[k] ?? Theme.accent);
            ctx.lineWidth = lineWidth;
            ctx.lineJoin = "round";
            ctx.lineCap = "round";
            ctx.beginPath();
            let started = false;
            s.forEach((v, i) => {
                if (v === null || v === undefined)
                    return;
                const x = colW * (i + 0.5);
                const y = pad + (1 - (v - lo) / span) * (height - 2 * pad);
                if (!started) {
                    ctx.moveTo(x, y);
                    started = true;
                } else
                    ctx.lineTo(x, y);
            });
            ctx.stroke();
            if (root.fill > 0) {
                const first = s.findIndex(v => v !== null && v !== undefined);
                let last = n - 1;
                while (last > first && (s[last] === null || s[last] === undefined))
                    last--;
                ctx.lineTo(colW * (last + 0.5), height);
                ctx.lineTo(colW * (first + 0.5), height);
                ctx.closePath();
                ctx.globalAlpha = root.fill;
                ctx.fillStyle = String(colors[k] ?? Theme.accent);
                ctx.fill();
                ctx.globalAlpha = 1;
            }
            // Puntos en cada valor.
            ctx.fillStyle = String(colors[k] ?? Theme.accent);
            s.forEach((v, i) => {
                if (!root.dots || v === null || v === undefined)
                    return;
                ctx.beginPath();
                ctx.arc(colW * (i + 0.5), pad + (1 - (v - lo) / span) * (height - 2 * pad), 2.5, 0, 2 * Math.PI);
                ctx.fill();
            });
        });
    }
}
