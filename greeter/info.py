#!/usr/bin/env python3
"""Datos del sistema que el greeter necesita, en un solo JSON.

Uso: info.py [carpeta_de_estado]   (si se indica, la crea cuando falta)
Solo lee /etc/passwd, las sesiones de Wayland y sysfs.
"""
import configparser
import glob
import json
import os
import pwd
import shlex
import sys


# ---------- usuarios: cuentas de persona con un shell válido ----------
def users():
    out = []
    for p in pwd.getpwall():
        if 1000 <= p.pw_uid < 60000 and not p.pw_shell.endswith(("nologin", "false")):
            out.append({"name": p.pw_name, "shell": p.pw_shell})
    return out


# ---------- sesiones: un .desktop por sesión, comando como lista ----------
def sessions():
    out = []
    for path in sorted(glob.glob("/usr/share/wayland-sessions/*.desktop")):
        ini = configparser.ConfigParser(interpolation=None, strict=False)
        ini.optionxform = str
        try:
            ini.read(path, encoding="utf-8")
            e = ini["Desktop Entry"]
            if e.get("Hidden") == "true" or e.get("NoDisplay") == "true":
                continue
            # Los códigos %f, %u... no significan nada en una sesión.
            argv = [a for a in shlex.split(e["Exec"]) if not a.startswith("%")]
            desktops = [d for d in e.get("DesktopNames", "").split(";") if d]
            out.append({
                "id": os.path.basename(path)[: -len(".desktop")],
                "name": e["Name"],
                "argv": argv,
                "desktops": desktops,
            })
        except (KeyError, ValueError, configparser.Error):
            continue  # un archivo roto no debe dejar sin login
    return out


if len(sys.argv) > 1:
    try:
        os.makedirs(sys.argv[1], exist_ok=True)
    except OSError:
        pass

print(json.dumps({
    "users": users(),
    "sessions": sessions(),
    "capsLeds": glob.glob("/sys/class/leds/*capslock/brightness"),
}))
