#!/usr/bin/env python3
"""Capturas de niri-shell.

    capture.py shot region "X,Y WxH"   guarda y copia esa zona
    capture.py shot output NOMBRE      guarda y copia ese monitor
    capture.py ocr "X,Y WxH"           imprime el texto reconocido en la zona
    capture.py saved RUTA              avisa de una grabación terminada

La imagen va a ~/Pictures/Screenshots, igual que las de niri. El aviso se queda
esperando: clic en él abre la captura en satty.
"""
import os
import subprocess
import sys
import time

LANGS = ("spa", "eng")


def notify(title, body, icon="", action=None):
    """`action` = (etiqueta, orden): se ejecuta si se hace clic en el aviso."""
    command = ["notify-send", "-a", "Captura", title, body]
    if icon:
        command += ["-i", icon]
    if action:
        command += ["-A", "default=" + action[0]]
    try:
        out = subprocess.run(command, capture_output=True, text=True, timeout=600).stdout
    except subprocess.TimeoutExpired:
        return
    if action and out.strip() == "default":
        subprocess.Popen(action[1], start_new_session=True)


def target(kind, value):
    return ["-g", value] if kind == "region" else ["-o", value]


def shot(kind, value):
    folder = os.path.expanduser("~/Pictures/Screenshots")
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, time.strftime("Screenshot from %Y-%m-%d %H-%M-%S.png"))
    result = subprocess.run(["grim"] + target(kind, value) + [path], capture_output=True, text=True)
    if result.returncode:
        notify("No se pudo capturar", result.stderr.strip()[:200])
        return 1
    with open(path, "rb") as image:
        # wl-copy se queda sirviendo en segundo plano: nada de tuberías.
        subprocess.run(["wl-copy", "--type", "image/png"], stdin=image,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    notify("Captura guardada", "Copiada al portapapeles. Clic para editarla.", path,
           ("Editar", ["satty", "--filename", path, "--output-filename", path]))
    return 0


def languages():
    out = subprocess.run(["tesseract", "--list-langs"], capture_output=True, text=True).stdout.split()
    return "+".join(code for code in LANGS if code in out)


def ocr(geometry):
    # Al doble de tamaño tesseract acierta mucho más con texto de pantalla.
    image = subprocess.run(["grim", "-s", "2", "-g", geometry, "-"], capture_output=True)
    if image.returncode:
        return 1
    command = ["tesseract", "stdin", "stdout"]
    langs = languages()
    if langs:
        command += ["-l", langs]
    result = subprocess.run(command, input=image.stdout, capture_output=True)
    sys.stdout.write(result.stdout.decode(errors="replace").strip())
    return result.returncode


def main(argv):
    if len(argv) == 3 and argv[0] == "shot" and argv[1] in ("region", "output"):
        return shot(argv[1], argv[2])
    if len(argv) == 2 and argv[0] == "ocr":
        return ocr(argv[1])
    if len(argv) == 2 and argv[0] == "saved":
        notify("Grabación guardada", argv[1] + "\nClic para abrirla.", "", ("Abrir", ["xdg-open", argv[1]]))
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
