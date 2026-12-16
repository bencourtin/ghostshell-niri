#!/usr/bin/env python3
"""Añade o quita en gtk.css (GTK 4) el @import del tema de Nautilus.

    nautilus.py status   "on" si el @import está puesto, "off" si no
    nautilus.py diff     lo que cambiaría `on`, sin escribir nada
    nautilus.py on       copia de seguridad y añade el @import
    nautilus.py off      quita solo esa línea y borra el CSS generado

Solo toca su propia línea. Si gtk.css es un enlace (p. ej. a un repo de
dotfiles) escribe en el destino y el enlace se conserva.
"""
import difflib
import os
import shutil
import sys
import time
from pathlib import Path

LINE = '@import url("matugen-nautilus.css");'
config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
gtk = config / "gtk-4.0" / "gtk.css"
generated = gtk.parent / "matugen-nautilus.css"
backups = config / "niri-shell" / "backup"


def read():
    return gtk.read_text() if gtk.exists() else ""


def present(text):
    return any(line.strip() == LINE for line in text.splitlines())


def added(text):
    """CSS exige los @import antes de cualquier regla: va tras el último."""
    lines = text.splitlines(keepends=True)
    if lines and not lines[-1].endswith("\n"):
        lines[-1] += "\n"
    imports = [i for i, l in enumerate(lines) if l.lstrip().startswith("@import")]
    lines.insert(imports[-1] + 1 if imports else 0, LINE + "\n")
    return "".join(lines)


def write(text):
    target = Path(os.path.realpath(gtk))
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists():
        backups.mkdir(parents=True, exist_ok=True)
        shutil.copy2(target, backups / f"gtk.css.{time.strftime('%Y%m%d-%H%M%S')}")
    tmp = target.with_name(target.name + ".tmp")
    tmp.write_text(text)
    if target.exists():
        shutil.copymode(target, tmp)
    os.replace(tmp, target)


def main(cmd):
    text = read()
    if cmd == "status":
        print("on" if present(text) else "off")
    elif cmd == "diff":
        if not present(text):
            name = os.path.realpath(gtk).replace(str(Path.home()), "~", 1)
            sys.stdout.writelines(difflib.unified_diff(
                text.splitlines(keepends=True), added(text).splitlines(keepends=True), name, name, n=2))
    elif cmd == "on":
        if not present(text):
            write(added(text))
    elif cmd == "off":
        if present(text):
            write("".join(l for l in text.splitlines(keepends=True) if l.strip() != LINE))
        generated.unlink(missing_ok=True)
    else:
        sys.exit("uso: nautilus.py status|diff|on|off")


main(sys.argv[1] if len(sys.argv) == 2 else "")
