// Greeter de niri-shell (pantalla de inicio de sesión sobre greetd).
//
//   qs -p ~/proyectos/niri-shell/greeter      # vista previa: no autentica nada
//
// Con GREETD_SOCK (lanzado por greetd) ocupa todas las pantallas y autentica.

import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    // ---------- vista previa: una ventana normal ----------
    LazyLoader {
        active: Greeter.preview
        FloatingWindow {
            title: "Greeter (vista previa)"
            implicitWidth: 1440
            implicitHeight: 900
            fullscreen: Quickshell.env("NIRI_GREETER_WINDOWED") !== "1"
            onClosed: Qt.quit()
            Scene {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: leave()
                function leave() {
                    if (Greeter.phase === "prompt")
                        Greeter.cancel();
                    else if (Greeter.secret)
                        Greeter.secret = "";
                    else
                        Qt.quit();
                }
            }
        }
    }

    // ---------- real: una capa por pantalla ----------
    Variants {
        model: Greeter.preview ? [] : Quickshell.screens
        delegate: PanelWindow {
            id: window
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "niri-greeter"
            // Solo una pantalla puede tener el teclado.
            WlrLayershell.keyboardFocus: modelData === Quickshell.screens[0] ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            Scene {
                anchors.fill: parent
                Keys.onEscapePressed: {
                    if (Greeter.phase === "prompt")
                        Greeter.cancel();
                    else
                        Greeter.secret = "";
                }
            }
        }
    }
}
