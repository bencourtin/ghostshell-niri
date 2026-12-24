// WeatherSun: pestaña Sol y luna. El arco del día con el sol donde está ahora y
// el tramo de UV alto, y la luna con su fase, salida y puesta.

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.services
import qs.components
import "../services/WeatherCalc.js" as Calc

ColumnLayout {
    id: root
    property var w
    property real nowMs
    property bool live: false       // ¿a la vista y con animaciones?
    spacing: 8

    readonly property var today: w.sun[0]
    // Cerca de los polos puede no haber salida ni puesta.
    readonly property bool hasSun: (today?.rise ?? "").length > 10 && (today?.set ?? "").length > 10 && today.set > today.rise
    readonly property real rise: hasSun ? Calc.minutes(today.rise) : 0
    readonly property real set: hasSun ? Calc.minutes(today.set) : 1
    readonly property real now: Calc.minutes(Calc.localIso(nowMs, w.offsetSec))
    readonly property real part: (now - rise) / (set - rise)
    readonly property bool up: part > 0 && part < 1
    readonly property var band: {
        const b = Calc.uvBand(w.dayHours);
        return b && hasSun ? {from: Math.max(b.from * 60, rise), to: Math.min(b.to * 60, set), label: "UV alto " + b.from + "–" + b.to + " h"} : null;
    }
    function span(min: real): string {
        const m = Math.round(min);
        return m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "");
    }

    WeatherCard {
        title: "Sol"
        note: !root.hasSun ? "" : root.up ? "ahora " + Calc.clock(root.now) : root.part <= 0 ? "sale en " + root.span(root.rise - root.now) : "se puso hace " + root.span(root.now - root.set)
        WeatherText { visible: !root.hasSun; text: "Hoy el sol no sale o no se pone en esta ciudad." }
        Item {
            id: sky
            visible: root.hasSun
            Layout.fillWidth: true
            implicitHeight: 136
            readonly property real cx: width / 2
            readonly property real base: 114
            readonly property real rx: width / 2 - 16
            readonly property real ry: 98
            // Ángulo del arco (180° amanecer, 360° atardecer) de un minuto del día.
            function angle(min: real): real { return 180 + 180 * (min - root.rise) / (root.set - root.rise); }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillGradient: LinearGradient {
                        x1: 0; y1: sky.base - sky.ry; x2: 0; y2: sky.base
                        GradientStop { position: 0; color: Theme.alpha(Theme.accent, 0.28) }
                        GradientStop { position: 1; color: Theme.alpha(Theme.accent, 0) }
                    }
                    PathAngleArc { centerX: sky.cx; centerY: sky.base; radiusX: sky.rx; radiusY: sky.ry; startAngle: 180; sweepAngle: 180 }
                }
                ShapePath {
                    strokeColor: Theme.alpha(Theme.overlay, 0.35); strokeWidth: 2.5; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [1.5, 2.5]
                    PathAngleArc { centerX: sky.cx; centerY: sky.base; radiusX: sky.rx; radiusY: sky.ry; startAngle: 180; sweepAngle: 180 }
                }
                ShapePath {
                    strokeColor: root.band ? "#ffb347" : "transparent"; strokeWidth: 5; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                    PathAngleArc {
                        centerX: sky.cx; centerY: sky.base; radiusX: sky.rx; radiusY: sky.ry
                        startAngle: root.band ? sky.angle(root.band.from) : 180
                        sweepAngle: root.band ? sky.angle(root.band.to) - startAngle : 0
                    }
                }
            }
            Rectangle { y: sky.base; width: parent.width; height: 2; color: Theme.alpha(Theme.overlay, 0.35) }
            WeatherText {
                visible: root.band !== null
                anchors.horizontalCenter: parent.horizontalCenter
                y: 44
                mono: true
                color: Theme.light ? "#8a4b00" : "#ffb347"
                text: root.band?.label ?? ""
            }
            Item {
                readonly property real a: Math.PI * (1 - Math.max(0, Math.min(1, root.part)))
                x: sky.cx + sky.rx * Math.cos(a)
                y: sky.base - sky.ry * Math.sin(a)
                opacity: root.up ? 1 : 0.45
                Rectangle {
                    id: halo
                    anchors.centerIn: parent
                    width: 30; height: 30; radius: 15
                    color: "#ffd86b"
                    opacity: 0.3
                    SequentialAnimation on scale {
                        running: root.live && root.up
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) halo.scale = 1
                        NumberAnimation { to: 1.18; duration: 1500; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 1500; easing.type: Easing.InOutSine }
                    }
                }
                Rectangle { anchors.centerIn: parent; width: 17; height: 17; radius: 9; color: "#ffd86b"; border.width: Theme.light ? 1 : 0; border.color: "#8a4b00" }
            }
        }
        RowLayout {
            visible: root.hasSun
            Layout.fillWidth: true
            uniformCellSizes: true
            Repeater {
                model: [["Amanecer", Calc.clock(root.rise)], ["Día", root.span(root.set - root.rise)], ["Atardecer", Calc.clock(root.set)]]
                delegate: Column {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 2
                    WeatherText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[0] }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[1]; color: Theme.text; font.family: Theme.font.mono; font.pixelSize: 13; font.weight: Font.DemiBold }
                }
            }
        }
        Flow {
            visible: root.hasSun
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                // Hora dorada: la última antes de la puesta. Mediodía: el punto medio.
                model: [["Hora dorada " + Calc.clock(root.set - 60) + "–" + Calc.clock(root.set), true], ["Mediodía solar " + Calc.clock((root.rise + root.set) / 2), false]]
                delegate: Rectangle {
                    required property var modelData
                    width: chip.implicitWidth + 20
                    height: 28
                    radius: 14
                    color: modelData[1] ? Qt.rgba(1, 0.7, 0.28, 0.22) : Theme.alpha(Theme.accent, 0.14)
                    WeatherText { id: chip; anchors.centerIn: parent; color: Theme.text; text: modelData[0] }
                }
            }
        }
    }

    WeatherCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            // Disco oscuro con la parte iluminada encima. En el hemisferio sur se
            // ve girado: la luna creciente se ilumina por la izquierda.
            Canvas {
                id: moon
                implicitWidth: 88
                implicitHeight: 88
                readonly property real phase: root.w.moon.phase
                readonly property bool south: root.w.lat < 0
                onPhaseChanged: requestPaint()
                onSouthChanged: requestPaint()
                rotation: south ? 180 : 0
                onPaint: {
                    const g = getContext("2d"), r = 38;
                    g.reset();
                    g.translate(44, 44);
                    const disc = (x, y, rad, color) => { g.fillStyle = color; g.beginPath(); g.arc(x, y, rad, 0, 2 * Math.PI); g.fill(); };
                    disc(0, 0, 43, "rgba(241,234,208,0.14)");
                    disc(0, 0, r, "#4a4a56");
                    // Contorno iluminado: medio círculo y el terminador (una elipse).
                    const waxing = phase < 0.5, k = Math.cos(2 * Math.PI * phase), side = waxing ? 1 : -1;
                    g.save();
                    g.beginPath();
                    for (let i = 0; i <= 40; i++) {
                        const a = -Math.PI / 2 + Math.PI * i / 40;
                        g.lineTo(side * r * Math.cos(a), r * Math.sin(a));
                    }
                    for (let i = 40; i >= 0; i--) {
                        const a = -Math.PI / 2 + Math.PI * i / 40;
                        g.lineTo(side * k * r * Math.cos(a), r * Math.sin(a));
                    }
                    g.closePath();
                    g.clip();
                    disc(0, 0, r, "#f1ead0");
                    disc(-14, -9, 7, "#d9d0ae");
                    disc(10, 7, 9, "#d9d0ae");
                    disc(-6, 15, 4.5, "#d9d0ae");
                    disc(12, -15, 4, "#d9d0ae");
                    g.restore();
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text { text: root.w.moon.name; color: Theme.text; font.family: Theme.font.sans; font.pixelSize: 15; font.weight: Font.Bold }
                WeatherText { font.pixelSize: 12; text: Math.round(root.w.moon.lit * 100) + " % iluminada" }
                WeatherText {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    wrapMode: Text.Wrap
                    mono: true
                    color: Theme.text
                    // En el orden en que ocurren hoy; algún día al mes falta uno.
                    text: {
                        const m = root.w.moon, e = [];
                        if (m.rise !== null) e.push([m.rise, "sale " + Calc.clock(m.rise)]);
                        if (m.set !== null) e.push([m.set, "se pone " + Calc.clock(m.set)]);
                        return e.sort((a, b) => a[0] - b[0]).map(x => x[1]).join(" · ");
                    }
                }
                WeatherText {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    readonly property var night: root.w.hours.filter(h => !h.isDay)
                    readonly property bool clear: night.length > 0 && night.filter(h => h.code <= 1).length > night.length / 2
                    text: !clear ? "Noche con nubes: poco cielo a la vista." : root.w.moon.lit > 0.6 ? "Noche despejada, con mucha luz de luna." : "Noche despejada y oscura: buena para ver estrellas."
                }
            }
        }
    }
}
