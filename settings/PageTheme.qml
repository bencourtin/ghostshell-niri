import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.components

// PageTheme: todo lo que alimenta a matugen, con efecto inmediato.
//   Origen    fondo de pantalla (miniaturas) o color manual (semillas)
//   Modo      claro / oscuro
//   Esquema   los de matugen + contraste (-1..1)
//   Paleta    la generada de verdad (colors.json)
//   Aplicar a Quickshell (siempre). Los demás destinos escribirían en
//             configuraciones de otras apps: atenuados hasta aprobarlo.
//   Comando   el matugen exacto que se ejecuta

ColumnLayout {
    id: root
    spacing: 12

    // Semillas de "color manual" (las del mockup, para modo oscuro y claro).
    readonly property var seeds: ["#5ee6d0", "#c3b0ff", "#9be08a", "#ffb08a", "#74d4ff", "#ff9ec4"]

    // ---------- Nautilus: el @import en gtk.css se muestra antes de escribirlo ----------
    property string nautilusDiff: ""
    function nautilus(cmd: string) {
        naut.cmd = cmd;
        naut.command = [Quickshell.shellDir + "/scripts/nautilus.py", cmd];
        naut.running = true;
    }
    Process {
        id: naut
        property string cmd
        stdout: StdioCollector {
            id: nautOut
        }
        onExited: code => {
            if (code !== 0)
                return;
            if (cmd === "diff") {
                // Sin diferencias: el @import ya está, se enciende sin preguntar.
                if (nautOut.text === "")
                    Config.theme.applyNautilus = true;
                else
                    root.nautilusDiff = nautOut.text;
            } else if (cmd === "on") {
                root.nautilusDiff = "";
                Config.theme.applyNautilus = true;
            } else if (cmd === "off") {
                Config.theme.applyNautilus = false;
            }
        }
    }

    Section {
        title: "Origen del color"
        ChipGroup {
            Layout.fillWidth: true
            options: [["wallpaper", "Fondo de pantalla"], ["color", "Color manual"]]
            current: Config.theme.source
            onPicked: v => Config.theme.source = v
        }
        WallpaperGrid {
            Layout.fillWidth: true
            visible: Config.theme.source === "wallpaper"
            limit: 6
            thumbHeight: 64
        }
        Flow {
            Layout.fillWidth: true
            visible: Config.theme.source === "color"
            spacing: 10
            Repeater {
                model: root.seeds
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool on: Config.theme.seedColor.toLowerCase() === modelData
                    width: 44
                    height: 44
                    radius: 22
                    color: modelData
                    border.width: on ? 3 : 0
                    border.color: Theme.text
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Config.theme.seedColor = parent.modelData
                    }
                }
            }
        }
    }

    Section {
        title: "Modo"
        ChipGroup {
            Layout.fillWidth: true
            options: [["dark", "Oscuro"], ["light", "Claro"]]
            current: Config.theme.mode
            onPicked: v => Config.theme.mode = v
        }
    }

    Section {
        title: "Esquema de matugen"
        ChipGroup {
            Layout.fillWidth: true
            options: Theme.schemes.map(s => [s, s])
            current: Config.theme.scheme
            onPicked: v => Config.theme.scheme = v
        }
        ValueSlider {
            Layout.fillWidth: true
            label: "Contraste"
            from: -10
            to: 10
            value: Math.round(Config.theme.contrast * 10)
            display: (value / 10).toFixed(1)
            onMoved: v => Config.theme.contrast = v / 10
        }
    }

    Section {
        title: "Paleta generada" + (Theme.generating ? " · generando…" : "")
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [["Primario", "primary"], ["Secundario", "secondary"], ["Terciario", "tertiary"], ["Superficie", "surfaceContainer"], ["Error", "danger"]]
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 5
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 44
                        radius: 12
                        color: Theme.colors[modelData[1]]
                        border.width: 1
                        border.color: Theme.alpha(Theme.overlay, 0.15)
                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.anim.normal
                            }
                        }
                    }
                    Text {
                        text: modelData[0]
                        color: Theme.text
                        font.family: Theme.font.sans
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    Section {
        title: "Aplicar tema a"
        ChipGroup {
            Layout.fillWidth: true
            options: [["qs", "Quickshell"], ["niri", "Bordes de niri"], ["term", "Terminal"], ["gtk", "GTK"], ["qt", "Qt"], ["ff", "Firefox"], ["spotify", "Spotify"], ["obsidian", "Obsidian"], ["nautilus", "Nautilus"], ["zed", "Zed"]]
            multi: true
            // Quickshell va siempre; Obsidian y Spotify se encienden y apagan (no instalan nada).
            current: ["qs", Config.theme.applyObsidian ? "obsidian" : "", Config.theme.applySpotify ? "spotify" : "", Config.theme.applyNautilus ? "nautilus" : "", Config.theme.applyZed ? "zed" : ""]
            disabled: ["niri", "term", "gtk", "qt", "ff"]
            onPicked: value => {
                if (value === "obsidian")
                    Config.theme.applyObsidian = !Config.theme.applyObsidian;
                else if (value === "spotify")
                    Config.theme.applySpotify = !Config.theme.applySpotify;
                else if (value === "nautilus")
                    root.nautilus(Config.theme.applyNautilus ? "off" : "diff");
                else if (value === "zed") {
                    // Encender regenera (Theme.genKey); apagar borra el tema generado.
                    Config.theme.applyZed = !Config.theme.applyZed;
                    if (!Config.theme.applyZed)
                        Quickshell.execDetached([Quickshell.shellDir + "/scripts/zed.py", "off"]);
                }
            }
            disabledTip: "Escribiría en la configuración de otra app (p. ej. ~/.config/niri/colors.kdl): pendiente de tu aprobación"
        }
        Text {
            Layout.fillWidth: true
            visible: root.nautilusDiff !== ""
            textFormat: Text.PlainText
            wrapMode: Text.WrapAnywhere
            text: root.nautilusDiff.replace(/\s+$/, "")
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: 11
        }
        ChipGroup {
            Layout.fillWidth: true
            visible: root.nautilusDiff !== ""
            options: [["on", "Aplicar este cambio"], ["no", "Cancelar"]]
            current: ""
            onPicked: value => {
                if (value === "on")
                    root.nautilus("on");
                else
                    root.nautilusDiff = "";
            }
        }
        Text {
            Layout.fillWidth: true
            visible: Config.theme.applyNautilus
            wrapMode: Text.Wrap
            text: "Nautilus toma los colores al reabrirlo (nautilus -q)."
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
        Text {
            Layout.fillWidth: true
            visible: Config.theme.applyZed
            wrapMode: Text.Wrap
            text: "En Zed, elige una vez Matugen Dark o Matugen Light con Ctrl+K Ctrl+T (las versiones Solid van sin transparencia). Después sigue al fondo solo."
            color: Theme.muted
            font.family: Theme.font.sans
            font.pixelSize: 11
        }
    }

    Section {
        title: "Comando"
        Text {
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            text: {
                const t = Config.theme;
                const src = t.source === "wallpaper" ? "image " + t.wallpaper.replace("/home/" + Session.user, "~") + " --source-color-index 0" : "color hex \"" + t.seedColor + "\"";
                return "matugen " + src + " -m " + t.mode + " -t scheme-" + t.scheme + " --contrast " + Number(t.contrast).toFixed(1);
            }
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: 12
        }
    }
}
