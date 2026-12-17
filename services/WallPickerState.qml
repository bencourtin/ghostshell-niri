pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// WallPickerState: el selector de fondos (Panels "walls"; panels/WallPicker.qml).
//
// Elegir un fondo lo aplica de verdad (vista previa). "Aplicar" lo conserva;
// cerrar de cualquier otra forma vuelve al que había al abrir.
//
// Wallhaven: solo SFW (purity=100) y al menos 1920×1080, sin clave. Lo que se
// previsualiza se descarga a la caché; a tu carpeta solo se copia al aplicar.
// Solo se descarga de *.wallhaven.cc por https y se comprueba que sea imagen.

Singleton {
    id: root

    readonly property string cache: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/niri-shell/walls"
    readonly property bool open: Panels.current === "walls"

    property string tab: "local"        // local | web
    property string query: ""
    property var sorts: [["relevance", "Relevancia"], ["toplist", "Top"], ["random", "Azar"], ["date_added", "Recientes"]]
    property int sortIndex: 0
    property var results: []            // [{id, url, thumb, resolution, size, name}]
    property string status: ""
    property bool downloading: false

    property string previous: ""        // fondo al abrir
    property string chosen: ""          // ruta en vista previa ("" = sin cambios)
    property bool fromWeb: false
    property bool _committed: false
    property bool _cancelled: false
    property double _lastSearch: 0

    onOpenChanged: {
        if (open) {
            previous = "";
            chosen = "";
            fromWeb = false;
            _committed = false;
            _cancelled = false;
            status = "";
            return;
        }
        download.running = false;
        if (_committed || chosen === "")
            return;
        // Solo "Cancelar" / Esc deshacen la vista previa; cerrar de otra
        // forma (clic fuera) conserva el fondo elegido.
        if (_cancelled) {
            if (previous !== "")
                Wallpapers.apply(previous);
        } else {
            commit();
        }
    }

    // ---------- locales ----------
    function localPaths(): var {
        const list = [];
        for (let i = 0; i < Wallpapers.model.count; i++)
            list.push(Wallpapers.model.get(i, "filePath"));
        return list;
    }
    // El fondo anterior se toma justo antes de la primera vista previa: al
    // abrir puede que todavía no se haya resuelto.
    function remember() {
        if (chosen === "")
            previous = Wallpapers.current;
    }
    function pick(path: string) {
        remember();
        chosen = path;
        fromWeb = false;
        Wallpapers.apply(path);
    }
    function step(delta: int) {
        const list = localPaths();
        if (!list.length)
            return;
        const i = list.indexOf(chosen || Wallpapers.current);
        pick(list[((i < 0 ? 0 : i + delta) + list.length) % list.length]);
    }
    function random() {
        const list = localPaths().filter(p => p !== (chosen || Wallpapers.current));
        if (list.length)
            pick(list[Math.floor(Math.random() * list.length)]);
    }

    // ---------- Wallhaven ----------
    readonly property string webUrl: "https://wallhaven.cc/search?purity=100&atleast=1920x1080&sorting=" + sorts[sortIndex][0] + "&q=" + encodeURIComponent(query)
    function search() {
        // La API permite 45 peticiones por minuto.
        if (Date.now() - _lastSearch < 1500)
            return;
        _lastSearch = Date.now();
        status = "Buscando…";
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            try {
                if (xhr.status === 200)
                    data = JSON.parse(xhr.responseText).data;
            } catch (e) {}
            if (!data) {
                root.status = xhr.status === 429 ? "Demasiadas búsquedas seguidas: espera un minuto." : "No pude consultar Wallhaven.";
                return;
            }
            root.results = data.filter(d => d.purity === "sfw").map(d => ({
                        id: d.id,
                        url: d.path,
                        thumb: d.thumbs.small,
                        resolution: d.resolution,
                        size: d.file_size
                    })).filter(d => root.safe(d));
            root.status = root.results.length ? "" : "Sin resultados.";
        };
        xhr.open("GET", "https://wallhaven.cc/api/v1/search?purity=100&atleast=1920x1080&sorting=" + sorts[sortIndex][0] + "&q=" + encodeURIComponent(query));
        xhr.send();
    }
    function nextSort() {
        sortIndex = (sortIndex + 1) % sorts.length;
        _lastSearch = 0;
        search();
    }
    // Las URL vienen de internet: solo las de Wallhaven y con forma conocida.
    function safe(item): bool {
        return /^[a-z0-9]+$/.test(item.id)
            && /^https:\/\/w\.wallhaven\.cc\/full\/[a-z0-9]+\/wallhaven-[a-z0-9]+\.(jpg|png)$/.test(item.url)
            && /^https:\/\/th\.wallhaven\.cc\/[a-z]+\/[a-z0-9]+\/[a-z0-9]+\.jpg$/.test(item.thumb);
    }
    function pickWeb(item) {
        if (downloading || !safe(item))
            return;
        downloading = true;
        status = "Descargando…";
        download.target = cache + "/wallhaven-" + item.id + "." + item.url.split(".").pop();
        download.command = ["curl", "-fsS", "--create-dirs", "--proto", "=https", "--max-filesize", "40000000", "--max-time", "60", "-o", download.target, "--", item.url];
        download.running = true;
    }
    Process {
        id: download
        property string target: ""
        onExited: code => {
            root.downloading = false;
            if (!root.open)
                return;
            if (code !== 0) {
                root.status = "La descarga falló.";
                return;
            }
            check.command = ["file", "--brief", "--mime-type", "--", target];
            check.running = true;
        }
    }
    Process {
        id: check
        stdout: StdioCollector {
            onStreamFinished: {
                if (!/^image\/(jpeg|png)/.test(text)) {
                    root.status = "Lo descargado no es una imagen.";
                    return;
                }
                if (!root.open)
                    return;
                root.status = "";
                root.remember();
                root.chosen = download.target;
                root.fromWeb = true;
                Wallpapers.apply(download.target);
            }
        }
    }

    // ---------- imágenes propias (soltadas en el selector) ----------
    function load(urls: var) {
        const paths = Array.from(urls).map(u => FileTray.toPath(String(u))).filter(p => /\.(png|jpe?g|webp)$/i.test(p));
        if (!paths.length) {
            status = "Solo imágenes png, jpg o webp.";
            return;
        }
        copy.first = Config.wallpaper.dir + "/" + paths[0].split("/").pop();
        // -n: nunca sobrescribe un fondo que ya tengas.
        copy.command = ["cp", "-n", "--", ...paths, Config.wallpaper.dir + "/"];
        copy.running = true;
    }
    Process {
        id: copy
        property string first: ""
        onExited: code => {
            if (code !== 0)
                root.status = "No pude copiar la imagen.";
            else if (root.open)
                root.pick(first);
        }
    }

    // ---------- cerrar ----------
    function commit() {
        _committed = true;
        if (fromWeb) {
            keep.target = Config.wallpaper.dir + "/" + chosen.split("/").pop();
            keep.command = ["cp", "-n", "--", chosen, keep.target];
            keep.running = true;
        }
    }
    function apply() {
        if (downloading)
            return;
        commit();
        Panels.close();
    }
    function cancel() {
        _cancelled = true;
        Panels.close();
    }
    Process {
        id: keep
        property string target: ""
        // Con la imagen ya en la carpeta, volver a fijarla para que el enlace
        // del fondo actual no apunte a la caché.
        onExited: code => {
            if (code === 0)
                Wallpapers.apply(target);
        }
    }
}
