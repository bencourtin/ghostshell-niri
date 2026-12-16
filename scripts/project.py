#!/usr/bin/env python3
"""Solo lectura, sin red.
  project.py status PID [RUTA_OCULTA...]  repo de la ventana cuyo proceso es PID
  project.py claude                      [{pid, root}] de cada "claude" en una terminal
"""
import json
import os
import subprocess
import sys


def processes():
    out = {}
    for name in os.listdir("/proc"):
        if not name.isdigit():
            continue
        try:
            with open(f"/proc/{name}/stat") as f:
                stat = f.read()
        except OSError:
            continue
        comm = stat[stat.index("(") + 1:stat.rindex(")")]
        rest = stat[stat.rindex(")") + 2:].split()
        out[int(name)] = {
            "comm": comm, "ppid": int(rest[1]), "pgrp": int(rest[2]),
            "tty": int(rest[4]), "tpgid": int(rest[5]), "start": int(rest[19]),
        }
    return out


def cwd(pid):
    try:
        return os.readlink(f"/proc/{pid}/cwd")
    except OSError:
        return None


def window_cwd(root):
    """La carpeta del programa en primer plano del terminal; si no, la de la ventana."""
    procs = processes()
    children = {}
    for pid, p in procs.items():
        children.setdefault(p["ppid"], []).append(pid)
    queue, found = [root], []
    while queue:
        pid = queue.pop()
        for child in children.get(pid, []):
            queue.append(child)
            p = procs[child]
            if p["tty"] and p["pgrp"] == p["tpgid"] and child == p["pgrp"]:
                found.append((p["start"], child))
    for _, pid in sorted(found, reverse=True):
        path = cwd(pid)
        if path:
            return path
    return cwd(root)


def git(path, *args):
    # fsmonitor apagado: la config de un repo no puede lanzar programas aquí.
    cmd = ["git", "--no-optional-locks", "-c", "core.fsmonitor=false", "-C", path, *args]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=2,
                           env={**os.environ, "GIT_TERMINAL_PROMPT": "0"})
    except (OSError, subprocess.TimeoutExpired):
        return None
    return r.stdout if r.returncode == 0 else None


def toplevel(path):
    out = git(path, "rev-parse", "--show-toplevel") if path else None
    return out.strip() if out else None


def status(pid, hidden):
    root = toplevel(window_cwd(pid))
    if not root or root in hidden:
        return None
    out = git(root, "status", "--porcelain=v2", "--branch", "--ignore-submodules=all")
    if out is None:
        return None
    info = {"path": root, "name": os.path.basename(root), "branch": "?",
            "ahead": 0, "behind": 0, "changes": 0, "files": []}
    for line in out.splitlines():
        if line.startswith("# branch.head "):
            info["branch"] = line.split(" ", 2)[2]
        elif line.startswith("# branch.ab "):
            _, _, ahead, behind = line.split()
            info["ahead"], info["behind"] = int(ahead), -int(behind)
        elif line[:1] in "12u?":
            if line[0] == "?":
                mark, name = "?", line[2:]
            else:
                # 1: ocho campos antes de la ruta; 2: nueve (y "ruta\torigen"); u: diez.
                skip = {"1": 8, "2": 9, "u": 10}[line[0]]
                parts = line.split(" ", skip)
                xy = parts[1].replace(".", "")
                mark, name = xy[:1] or "M", parts[skip].split("\t")[0]
            info["changes"] += 1
            if len(info["files"]) < 3:
                info["files"].append(mark + " " + os.path.basename(name.rstrip("/")))
    return info


def main():
    if sys.argv[1:2] == ["claude"]:
        found = []
        for pid, p in processes().items():
            # Sin terminal no es una sesión (p. ej. el "claude -p" del chat del shell).
            if p["comm"] == "claude" and p["tty"]:
                path = cwd(pid)
                found.append({"pid": pid, "root": toplevel(path) or path or "?"})
        print(json.dumps(found))
    elif sys.argv[1:2] == ["status"]:
        print(json.dumps(status(int(sys.argv[2]), set(sys.argv[3:]))))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
