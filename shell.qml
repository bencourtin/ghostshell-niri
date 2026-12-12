// niri-shell: punto de entrada.
//
// Ejecutar desde la carpeta del proyecto (sin enlazarlo a ~/.config/quickshell):
//   qs -p ~/proyectos/niri-shell
//
// Hito 1: solo carga los servicios (Config y Theme) y la vista de tema de
// desarrollo. La barra llega en el hito 2.

//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.dev

ShellRoot {
    // Fuerza la creación de los singletons al arrancar. Theme lanza matugen en
    // su Component.onCompleted; sin esta referencia no se crearía hasta que
    // algo lo usara.
    readonly property var _theme: Theme

    // Vista de tema: se abre al arrancar con NIRI_SHELL_PREVIEW=1 o por IPC.
    LazyLoader {
        id: previewLoader
        active: Quickshell.env("NIRI_SHELL_PREVIEW") === "1"
        ThemePreview {}
    }

    IpcHandler {
        target: "dev"
        function preview(): string {
            previewLoader.active = !previewLoader.active;
            return previewLoader.active ? "abierta" : "cerrada";
        }
    }
}
