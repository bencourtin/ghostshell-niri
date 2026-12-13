#!/usr/bin/env python3
"""Avisa qué programas tienen abierta una cámara.

    privacy.py [prefijo]     por defecto /dev/video

Cada 3 s mira los descriptores abiertos (solo los procesos propios son visibles)
e imprime una lista JSON de nombres cada vez que cambia. No hay una señal mejor:
muchas apps abren la cámara directamente, sin pasar por PipeWire.
"""
import glob
import json
import os
import sys
import time

# Abren los dispositivos para enumerarlos, no para grabar.
IGNORED = {"wireplumber"}


def holders(prefix):
    if not glob.glob(prefix + "*"):
        return []  # sin cámaras conectadas no hay nada que recorrer
    found = set()
    for folder in glob.glob("/proc/[0-9]*/fd"):
        try:
            targets = [os.readlink(os.path.join(folder, fd)) for fd in os.listdir(folder)]
            if any(t.startswith(prefix) for t in targets):
                with open(os.path.join(folder, "..", "comm")) as f:
                    found.add(f.read().strip())
        except OSError:
            continue  # de otro usuario, o ya terminó
    return sorted(found - IGNORED)


if __name__ == "__main__":
    prefix = sys.argv[1] if len(sys.argv) > 1 else "/dev/video"
    last = None
    while True:
        now = holders(prefix)
        if now != last:
            print(json.dumps(now), flush=True)
            last = now
        time.sleep(3)
