#!/usr/bin/env python3
"""Historial del portapapeles de niri-shell.

    clipboard.py store          guarda lo que llega por stdin (lo llama wl-paste --watch)
    clipboard.py list           imprime el historial en JSON, lo más nuevo primero
    clipboard.py copy ID        vuelve a copiar una entrada
    clipboard.py pin ID         fija o suelta
    clipboard.py delete ID      borra una entrada
    clipboard.py wipe           borra todo lo no fijado

Vive en ~/.local/state/niri-shell/clipboard, solo legible por el usuario. Lo que
un gestor de contraseñas marca como sensible no se guarda.
"""
import fcntl
import hashlib
import json
import os
import subprocess
import sys
import time

MAX_UNPINNED = 100
MAX_BYTES = 10 * 1024 * 1024
PREVIEW = 500
SENSITIVE = "x-kde-passwordManagerHint"
DEFAULT_SKIP = ["keepassxc", "bitwarden", "1password", "enpass", "seahorse"]
IMAGES = [(b"\x89PNG\r\n\x1a\n", "image/png"), (b"\xff\xd8\xff", "image/jpeg"),
          (b"GIF87a", "image/gif"), (b"GIF89a", "image/gif"), (b"BM", "image/bmp")]

ROOT = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"),
                    "niri-shell", "clipboard")
INDEX = os.path.join(ROOT, "index.json")


def image_type(data):
    for magic, mime in IMAGES:
        if data.startswith(magic):
            return mime
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "image/webp"
    return ""


def read_index():
    try:
        with open(INDEX, encoding="utf-8") as f:
            return json.load(f)
    except (FileNotFoundError, ValueError):
        return []


def write_private(path, data):
    """Escritura atómica con permisos 0600."""
    temp = path + ".tmp"
    fd = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "wb") as f:
        f.write(data)
    os.replace(temp, path)


def settings():
    """Ajustes > Privacidad > Portapapeles: (entradas máximas, días o 0)."""
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    try:
        with open(os.path.join(config, "niri-shell", "config.json"), encoding="utf-8") as f:
            prefs = json.load(f).get("prefs") or {}
        return (max(20, min(500, int(prefs.get("cb.max", MAX_UNPINNED)))),
                {"1 día": 1, "7 días": 7}.get(prefs.get("cb.exp"), 0))
    except (OSError, ValueError, TypeError, AttributeError):
        return MAX_UNPINNED, 0


def excluded():
    """¿La ventana con foco es de una app excluida (Ajustes > Lanzador)?"""
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    try:
        with open(os.path.join(config, "niri-shell", "config.json"), encoding="utf-8") as f:
            skip = (json.load(f).get("launcher") or {}).get("clipSkip")
        skip = [s.lower() for s in (DEFAULT_SKIP if skip is None else skip) if s]
        if not skip:
            return False
        out = subprocess.run(["niri", "msg", "--json", "focused-window"], capture_output=True, timeout=1)
        app = ((json.loads(out.stdout) or {}).get("app_id") or "").lower()
        return any(s in app for s in skip)
    except (OSError, ValueError, TypeError, AttributeError, subprocess.TimeoutExpired):
        return False


def expired(entry, days):
    """Por la fecha del contenido guardado; lo fijado no caduca."""
    if not days or entry["pinned"]:
        return False
    try:
        return time.time() - os.path.getmtime(os.path.join(ROOT, entry["id"])) > days * 86400
    except OSError:
        return False


def save(entries):
    """Recorta lo viejo, escribe el índice y borra los contenidos huérfanos."""
    kept, loose = [], 0
    limit, days = settings()
    for entry in entries:
        if expired(entry, days):
            continue
        if not entry["pinned"]:
            loose += 1
            if loose > limit:
                continue
        kept.append(entry)
    write_private(INDEX, json.dumps(kept, ensure_ascii=False).encode())
    wanted = {e["id"] for e in kept} | {"index.json", "lock"}
    for name in os.listdir(ROOT):
        if name not in wanted:
            os.unlink(os.path.join(ROOT, name))


def offered_types():
    try:
        out = subprocess.run(["wl-paste", "--list-types"], capture_output=True, timeout=3)
    except (OSError, subprocess.TimeoutExpired):
        return []
    return out.stdout.decode(errors="replace").split()


def make_entry(data, types):
    """La entrada para `data`, o None si no hay que guardarlo."""
    mime = image_type(data)
    plain = any(t.startswith(("text/plain", "UTF8_STRING", "STRING")) for t in types)
    if mime:
        # Con texto a la vez, se queda el texto (el otro observador lo guarda).
        if plain:
            return None
        preview = "Imagen %s · %d KB" % (mime.split("/")[1].upper(), max(1, len(data) // 1024))
        return {"kind": "image", "mime": mime, "preview": preview}
    # Copiar una imagen en el navegador ofrece también HTML: no es un texto útil.
    if not plain and any(t.startswith("image/") for t in types):
        return None
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        return None
    if not text.strip() or "\0" in text:
        return None
    return {"kind": "text", "mime": "text/plain;charset=utf-8",
            "preview": " ".join(text[:PREVIEW * 2].split())[:PREVIEW]}


def store():
    data = sys.stdin.buffer.read(MAX_BYTES + 1)
    if os.environ.get("CLIPBOARD_STATE", "data") != "data":
        return
    types = offered_types()
    if not data or len(data) > MAX_BYTES or SENSITIVE in types or excluded():
        return
    entry = make_entry(data, types)
    if entry is None:
        return
    entry["id"] = hashlib.sha256(data).hexdigest()[:32]
    with locked():
        entries = read_index()
        old = next((e for e in entries if e["id"] == entry["id"]), None)
        entry["pinned"] = bool(old and old["pinned"])
        write_private(os.path.join(ROOT, entry["id"]), data)
        save([entry] + [e for e in entries if e["id"] != entry["id"]])


def locked():
    """Los dos observadores (texto e imagen) pueden escribir a la vez."""
    os.makedirs(ROOT, mode=0o700, exist_ok=True)
    os.chmod(ROOT, 0o700)
    handle = open(os.path.join(ROOT, "lock"), "a")
    fcntl.flock(handle, fcntl.LOCK_EX)
    return handle


def main(argv):
    command = argv[0] if argv else ""
    if command == "store":
        store()
        return 0
    with locked():
        entries = read_index()
        if command == "list":
            if settings()[1]:          # caducar también al abrir el historial
                save(entries)
                entries = read_index()
            for entry in entries:
                entry["path"] = os.path.join(ROOT, entry["id"])
                try:
                    entry["time"] = int(os.path.getmtime(entry["path"]))
                except OSError:
                    entry["time"] = 0
            json.dump(entries, sys.stdout, ensure_ascii=False)
            return 0
        if command == "wipe":
            save([e for e in entries if e["pinned"]])
            return 0
        entry = next((e for e in entries if len(argv) > 1 and e["id"] == argv[1]), None)
        if entry is None:
            return 1
        if command == "delete":
            save([e for e in entries if e is not entry])
        elif command == "pin":
            entry["pinned"] = not entry["pinned"]
            save(entries)
        elif command != "copy":
            return 2
    if command == "copy":
        # Fuera del candado: al copiar, wl-paste vuelve a llamar a `store`.
        with open(os.path.join(ROOT, entry["id"]), "rb") as f:
            # wl-copy se queda sirviendo en segundo plano: nada de tuberías.
            return subprocess.run(["wl-copy", "--type", entry["mime"]], stdin=f,
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
