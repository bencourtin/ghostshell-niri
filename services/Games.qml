pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Games: juegos de Steam instalados.
//
//   libraryfolders.vdf        carpetas de la biblioteca y los appid de cada una
//   appmanifest_<appid>.acf   nombre de cada juego
//
// Se omiten Proton, Steam Linux Runtime y Steamworks. El fijado
// (Config.games.pinned) va primero. Se vuelve a leer al abrir el menú.

Singleton {
    id: root

    readonly property string steam: Quickshell.env("HOME") + "/.local/share/Steam"
    property var entries: []      // [{id, manifest}]
    property var names: ({})      // appid -> nombre
    property string starting: ""  // appid que se acaba de lanzar

    readonly property var list: entries.map(e => ({id: e.id, name: names[e.id] ?? ""}))
        .filter(g => g.name !== "" && !/^(Proton|Steam Linux Runtime|Steamworks)/i.test(g.name))
        .sort((a, b) => (b.id === Config.games.pinned) - (a.id === Config.games.pinned) || a.name.localeCompare(b.name))

    function icon(id: string): string {
        return "file://" + Quickshell.env("HOME") + "/.local/share/icons/hicolor/32x32/apps/steam_icon_" + id + ".png";
    }
    function pin(id: string) {
        Config.games.pinned = id;
    }
    // Lanzar desde el menú activa el modo juego (como el mockup).
    function launch(id: string) {
        if (!/^\d+$/.test(id))
            return;
        Quickshell.execDetached(["steam", "-applaunch", id]);
        starting = id;
        clear.restart();
        GameMode.expectGame();
    }
    Timer {
        id: clear
        interval: 8000
        onTriggered: root.starting = ""
    }

    // Recorre el VDF línea a línea: "path" abre una carpeta y cada línea
    // "appid" "tamaño" dentro de "apps" es un juego de esa carpeta.
    function parse(text: string) {
        const found = [];
        let path = "";
        let inApps = false;
        for (const line of text.split("\n")) {
            const p = line.match(/^\s*"path"\s+"(.*)"/);
            if (p)
                path = p[1];
            else if (/^\s*"apps"/.test(line))
                inApps = true;
            else if (inApps && /^\s*}/.test(line))
                inApps = false;
            else if (inApps) {
                const a = line.match(/^\s*"(\d+)"\s+"\d+"/);
                if (a)
                    found.push({id: a[1], manifest: path + "/steamapps/appmanifest_" + a[1] + ".acf"});
            }
        }
        entries = found;
    }

    FileView {
        id: folders
        path: root.steam + "/steamapps/libraryfolders.vdf"
        printErrors: false
        onLoaded: root.parse(text())
    }
    Instantiator {
        model: ScriptModel {
            values: root.entries
            objectProp: "manifest"
        }
        delegate: FileView {
            required property var modelData
            path: modelData.manifest
            printErrors: false
            onLoaded: {
                const m = text().match(/"name"\s+"(.*)"/);
                if (m)
                    root.names = Object.assign({}, root.names, {[modelData.id]: m[1]});
            }
        }
    }
    Connections {
        target: Panels
        function onCurrentChanged() {
            if (Panels.current === "games")
                folders.reload();
        }
    }
}
