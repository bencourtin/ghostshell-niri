// niri-shell: punto de entrada.
//
// Ejecutar desde la carpeta del proyecto (sin enlazarlo a ~/.config/quickshell):
//   qs -p ~/proyectos/niri-shell
//
// Hitos 1-5: tema, barra, centro de control, isla dinámica, paneles y ajustes.

//@ pragma UseQApplication
//@ pragma IconTheme Papirus
// ^ UseQApplication: los menús nativos de las apps de la bandeja necesitan
//   QApplication. IconTheme: Papirus (simbólicos oscuros, para el modo claro por defecto). Sin él, Qt busca íconos en el tema por defecto y
//   muchos de la bandeja salen vacíos. Los pragmas solo se leen al arrancar.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.bar
import qs.panels
import qs.dev

ShellRoot {
    // Fuerza la creación de Theme al arrancar (lanza matugen en su
    // Component.onCompleted; sin esta referencia esperaría a que algo lo use).
    readonly property var _theme: Theme
    // Igual con Idle: bloqueo/suspensión por inactividad (Ajustes > Pantalla y audio).
    readonly property var _idle: Idle
    // Registra su IPC desde el arranque.
    readonly property var _game: GameMode
    // Escucha a los hooks de Claude Code desde el arranque.
    readonly property var _claude: ClaudeCode
    // El historial del portapapeles registra desde el arranque.
    readonly property var _clipboard: Clipboard
    // Publica fondo, colores y clima para la pantalla de login.
    readonly property var _greeterExport: GreeterExport
    // Enfoque (restaura lo que dejó a medias), traductor e historial.
    readonly property var _focus: Focus
    readonly property var _translator: Translator
    readonly property var _history: History

    // Una barra por pantalla; Variants crea y destruye al conectar monitores.
    Variants {
        model: Quickshell.screens
        delegate: Bar {}
    }

    // Capa de paneles (centro de control, apagado), también una por pantalla.
    Variants {
        model: Quickshell.screens
        delegate: PanelLayer {}
    }

    // Lanzador: una sola ventana, creada al arrancar y oculta hasta abrirla.
    LauncherWindow {}

    // Tarjetas de aviso (una sola ventana, en el monitor con foco).
    ToastLayer {}

    // Tarjeta del traductor.
    Variants {
        model: Quickshell.screens
        delegate: TranslateLayer {}
    }

    // Selección para capturas, grabación y OCR.
    Variants {
        model: Quickshell.screens
        delegate: ShotLayer {}
    }

    // Vista de tema (desarrollo): NIRI_SHELL_PREVIEW=1 o por IPC.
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
