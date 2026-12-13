import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Lo que se ve en cada pantalla. Medidas en píxeles, tomadas del mockup.
Item {
    id: root

    // ---------- fondo ----------
    Rectangle {
        anchors.fill: parent
        color: "#2a261a"
    }
    Item {
        id: background
        anchors.fill: parent
        Image {
            id: wall
            anchors.fill: parent
            source: "file://" + Greeter.wallpaperPath
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(20 / 255, 16 / 255, 8 / 255, 0.2) }
                GradientStop { position: 1; color: Qt.rgba(20 / 255, 16 / 255, 8 / 255, 0.45) }
            }
        }
    }
    // Copia desenfocada, oculta: la usan los vidrios.
    MultiEffect {
        id: blurred
        anchors.fill: parent
        source: background
        blurEnabled: true
        blur: 1
        blurMax: 48
        saturation: 0.4
        autoPaddingEnabled: false
        visible: false
        layer.enabled: true
    }

    // ---------- equipo (arriba a la izquierda) ----------
    FileView {
        id: hostname
        path: "/etc/hostname"
        blockLoading: true
    }
    Glass {
        backdrop: blurred
        x: 14
        y: 14
        width: hostRow.implicitWidth + 40
        height: 48
        Row {
            id: hostRow
            anchors.centerIn: parent
            spacing: 12
            Text { text: "niri"; font { family: Theme.mono; pixelSize: 12; bold: true } color: Theme.text }
            Text { text: hostname.text().trim(); font { family: Theme.mono; pixelSize: 12 } color: Theme.muted }
        }
    }

    // ---------- isla de estado ----------
    Glass {
        id: island
        backdrop: blurred

        readonly property var status: {
            if (Greeter.phase === "auth")
                return ["Autenticando…", Theme.accent];
            if (Greeter.phase === "start")
                return ["Sesión autorizada", Theme.ok];
            if (Greeter.ask)
                return ["Haz clic otra vez para confirmar", Theme.warm];
            if (Greeter.note)
                return [Greeter.note, Theme.warm];
            if (Greeter.phase === "form" && Greeter.failures > 0 && !Greeter.secret)
                return ["Contraseña incorrecta · intento " + Greeter.failures, Theme.danger];
            if (Greeter.capsLock)
                return ["Bloq Mayús activado", Theme.warm];
            if (Greeter.phase === "prompt")
                return ["Falta un dato más", Theme.accent];
            return ["Bienvenido de vuelta", Theme.accent];
        }
        anchors.horizontalCenter: parent.horizontalCenter
        y: 14
        width: Math.min(statusRow.implicitWidth + 44, root.width - 600)
        height: 48
        Behavior on width { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.5 } }

        Accessible.role: Accessible.StatusBar
        Accessible.name: status[0]

        Row {
            id: statusRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle { width: 10; height: 10; radius: 5; color: island.status[1]; anchors.verticalCenter: parent.verticalCenter }
            Text { text: island.status[0]; font { family: Theme.sans; pixelSize: 13; bold: true } color: Theme.text }
        }
    }

    // ---------- teclado y energía (arriba a la derecha) ----------
    Glass {
        backdrop: blurred
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 14
        width: sysRow.implicitWidth + 8
        height: 52
        radius: 26

        Row {
            id: sysRow
            anchors.centerIn: parent
            spacing: 4
            Btn {
                label: "Cambiar distribución de teclado"
                width: kb.implicitWidth + 28
                color: Theme.soft
                enabled: Greeter.hasNiri
                opacity: enabled ? 1 : 0.4
                onClicked: Greeter.nextLayout()
                Text { id: kb; anchors.centerIn: parent; text: Greeter.layout; font { family: Theme.mono; pixelSize: 12; weight: Font.DemiBold } color: Theme.text }
            }
            Repeater {
                model: [["suspend", "Suspender"], ["reboot", "Reiniciar"], ["poweroff", "Apagar"]]
                delegate: Btn {
                    required property var modelData
                    readonly property bool asking: Greeter.ask === modelData[0]
                    label: modelData[1]
                    width: asking ? confirm.implicitWidth + 28 : 44
                    color: asking ? Theme.warm : modelData[0] === "poweroff" ? Theme.alpha(Theme.warm, 0.18) : Theme.soft
                    onClicked: Greeter.power(modelData[0])
                    Icon { anchors.centerIn: parent; visible: !parent.asking; name: parent.modelData[0]; color: parent.modelData[0] === "poweroff" ? Theme.warm : Theme.text }
                    Text { id: confirm; anchors.centerIn: parent; visible: parent.asking; text: "¿" + parent.modelData[1] + "?"; font { family: Theme.sans; pixelSize: 12; weight: Font.DemiBold } color: Theme.warmFg }
                }
            }
        }
    }

    // ---------- reloj, fecha y ciudades ----------
    SystemClock { id: clock; precision: SystemClock.Seconds }

    // La hora de Shanghái la calcula `date` con la zona horaria, sin fijar el desfase.
    property string shanghai: ""
    Process {
        id: shanghaiDate
        running: true
        command: ["date", "+%H:%M"]
        environment: ({ TZ: "Asia/Shanghai" })
        stdout: StdioCollector { onStreamFinished: root.shanghai = text.trim() }
    }
    Connections {
        target: clock
        function onMinutesChanged() { shanghaiDate.running = true; }
    }

    // Clima: solo el valor guardado; si no hay (sin red o sin exportar), se omite.
    FileView {
        id: weatherFile
        path: Greeter.weatherPath
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
    }
    readonly property var weather: {
        try {
            return JSON.parse(weatherFile.text());
        } catch (e) {
            return null;
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 78
        spacing: 10
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.45; shadowBlur: 0.6; shadowVerticalOffset: 2 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "HH:mm")
            font { family: Theme.sans; pixelSize: 120; bold: true }
            color: "#ffffff"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("zh_CN").toString(clock.date, "M月d日 dddd")
            font { family: Theme.cjk; pixelSize: 22 }
            color: "#ffffff"
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: cities.implicitWidth + 32
            height: 32
            radius: 16
            color: Qt.rgba(1, 1, 1, 0.16)
            Text {
                id: cities
                anchors.centerIn: parent
                text: "Santiago" + (root.weather?.home ? " " + root.weather.home.temp + "°" : "")
                    + " · 上海 " + root.shanghai + (root.weather?.other ? " " + root.weather.other.temp + "°" : "")
                font { family: Theme.mono; pixelSize: 13 }
                color: "#ffffff"
            }
        }
    }

    // ---------- tarjeta ----------
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 336
        width: 400

        LoginCard {
            id: card
            backdrop: blurred
            width: parent.width
            visible: Greeter.phase !== "start"
            focus: true
        }
        StartingCard {
            backdrop: blurred
            width: parent.width
            visible: Greeter.phase === "start"
        }
    }

    // ---------- aviso de vista previa ----------
    Text {
        visible: Greeter.preview
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        text: "VISTA PREVIA · “mal” falla · “codigo” pide un segundo dato · Esc sale"
        font { family: Theme.mono; pixelSize: 11 }
        color: "#ffffff"
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.5)
    }
}
