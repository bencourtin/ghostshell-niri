import QtQuick
import qs.services

// WeatherScene: fondo animado según el clima (shaders/weather.frag).
// El llenador (tarjeta, círculo de la isla, ícono de la barra) dice la ciudad,
// el radio y si está a la vista (`shown`). La escena solo avanza si además el
// modo de efectos lo permite; si no, queda un fotograma fijo.

Item {
    id: root

    property var city: Weather.home
    property bool shown: true
    property bool mountains: false
    property real radius: width / 2
    property real density: 0.35
    property int fps: 20
    // Para pruebas: {cond, tod, intensity, wind} en vez del clima real.
    property var sample: null

    readonly property bool available: Config.weather.animated && (sample !== null || (city?.ok ?? false))
    // "full" | "reduced" | "static". Animaciones del shell apagadas o modo
    // juego = fotograma fijo, sea cual sea el ajuste.
    readonly property string mode: GameMode.active || Theme.anim.scale === 0 ? "static"
        : Config.weather.effects === "full" && Config.advanced.animations === "reduced" ? "reduced"
        : Config.weather.effects
    readonly property bool running: available && shown && visible && mode !== "static"

    property real nowMs: Date.now()
    readonly property var wx: sample ?? (city?.ok ? Weather.scene(city, nowMs) : {cond: 0, tod: 1, intensity: 0, wind: 0})
    property real t: 3

    Timer {
        running: root.running
        interval: 1000 / (root.mode === "reduced" ? Math.min(root.fps, 15) : root.fps)
        repeat: true
        onTriggered: root.t = (root.t + interval / 1000) % 3600
    }
    // La hora del día (amanecer, noche...) cambia aunque no lleguen datos.
    Timer {
        running: root.available && root.shown
        interval: 60000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.nowMs = Date.now()
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.available
        vertexShader: Qt.resolvedUrl("../shaders/weather.vert.qsb")
        fragmentShader: Qt.resolvedUrl("../shaders/weather.frag.qsb")
        readonly property real time: root.mode === "static" ? 3 : root.t
        readonly property real cond: root.wx.cond
        readonly property real tod: root.wx.tod
        readonly property real intensity: root.wx.intensity
        readonly property real wind: root.wx.wind
        readonly property real dens: root.density * (root.mode === "reduced" ? 0.45 : 1)
        readonly property real mountains: root.mountains ? 1 : 0
        readonly property real radius: root.radius
        readonly property real width_: width
        readonly property real height_: height
        readonly property color accent: Theme.accent
    }
}
