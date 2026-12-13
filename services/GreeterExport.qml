pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Deja fondo, colores y clima donde el greeter pueda leerlos (el usuario
// `greeter` no puede entrar en tu home). Si la carpeta no existe, no hace nada.
Singleton {
    id: root

    function push() {
        const [h, o] = Weather.cities;
        const w = {};
        if (h?.ok)
            w.home = { temp: h.current.temp };
        if (o?.ok)
            w.other = { temp: o.current.temp };
        // Sin datos de clima se conserva el último exportado.
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/greeter-export.sh",
            Config.theme.wallpaper, Theme.colorsPath, Object.keys(w).length ? JSON.stringify(w) : ""]);
    }

    // Agrupa cambios seguidos.
    Timer {
        id: debounce
        interval: 2000
        running: true
        onTriggered: root.push()
    }
    // Cada cambio de fondo o tema termina en una generación de colores.
    Connections {
        target: Theme
        function onGeneratingChanged() {
            if (!Theme.generating)
                debounce.restart();
        }
    }
    Connections {
        target: Weather
        function onCitiesChanged() {
            debounce.restart();
        }
    }
}
