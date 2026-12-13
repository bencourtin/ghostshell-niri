pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// FileTray: archivos soltados en la isla, para arrastrarlos a otra ventana o
// adjuntarlos al chat. Solo guarda rutas (hasta 4, el más nuevo primero) y
// no se conserva al reiniciar el shell.
//
// Adjuntar: texto de hasta 100 KB se incluye en el mensaje; imágenes solo con
// ChatGPT (codex --image). El archivo se lee al adjuntarlo, no al soltarlo.

Singleton {
    id: root

    readonly property int limit: 4
    readonly property int maxText: 100 * 1024
    property var files: []        // [{path, name, size}]
    property var attached: null   // {path, name, kind: "text"|"image"|"none", content, reason}
    property var _queue: []

    // ---------- rutas y URL ----------
    function toUri(path: string): string {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }
    function toPath(url: string): string {
        if (!url.startsWith("file://"))
            return "";
        try {
            return decodeURIComponent(url.slice(7));
        } catch (e) {
            return "";
        }
    }
    function sizeText(bytes: real): string {
        return bytes >= 1e6 ? (bytes / 1e6).toFixed(1).replace(".", ",") + " MB" : Math.max(1, Math.round(bytes / 1e3)) + " kB";
    }
    function extension(name: string): string {
        const i = name.lastIndexOf(".");
        return i > 0 ? name.slice(i + 1).toLowerCase() : "";
    }

    // ---------- lista ----------
    function add(urls: var) {
        const paths = Array.from(urls).map(u => toPath(String(u))).filter(p => p !== "");
        if (!paths.length)
            return;
        _queue = _queue.concat(paths);
        next();
    }
    function next() {
        if (stat.running || !_queue.length)
            return;
        // Arreglo de argumentos; "--" para que un nombre no pase por opción.
        stat.command = ["stat", "-L", "--printf=%s\\t%F\\t%n\\0", "--"].concat(_queue);
        _queue = [];
        stat.running = true;
    }
    Process {
        id: stat
        stdout: StdioCollector {
            onStreamFinished: {
                const added = text.split("\0").filter(l => l !== "").map(l => {
                    const [size, type, ...rest] = l.split("\t");
                    const path = rest.join("\t");
                    return {path, name: path.split("/").pop(), size: Number(size), type};
                }).filter(f => f.type.startsWith("regular"));
                root.files = added.concat(root.files.filter(f => !added.some(a => a.path === f.path))).slice(0, root.limit);
            }
        }
        onExited: Qt.callLater(root.next)
    }
    function remove(path: string) {
        files = files.filter(f => f.path !== path);
    }
    function clear() {
        files = [];
    }

    // ---------- adjuntar al chat ----------
    function attach(file: var) {
        const ext = extension(file.name);
        const base = {path: file.path, name: file.name, content: "", reason: ""};
        if (["png", "jpg", "jpeg", "webp", "gif"].includes(ext)) {
            attached = Object.assign(base, {kind: "image"});
        } else if (file.size > maxText) {
            attached = Object.assign(base, {kind: "none", reason: "pesa más de 100 KB"});
        } else {
            attached = Object.assign(base, {kind: "reading"});
            reader.command = ["head", "-c", String(maxText + 1), "--", file.path];
            reader.running = true;
        }
    }
    function detach() {
        attached = null;
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.attached?.kind !== "reading")
                    return;
                // Un binario trae nulos o bytes que no son UTF-8.
                const binary = text.indexOf("\0") >= 0 || text.indexOf("�") >= 0;
                root.attached = Object.assign({}, root.attached, binary || text.length > root.maxText
                    ? {kind: "none", reason: binary ? "no es un archivo de texto" : "pesa más de 100 KB"}
                    : {kind: "text", content: text});
            }
        }
    }
}
