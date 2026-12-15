#!/usr/bin/env python3
"""Ajustes de niri desde el shell, en un archivo aparte que config.kdl incluye.

    niri-settings.py read              valores de tu config y sus atajos (JSON)
    niri-settings.py plan  ESTADO      genera, valida y muestra el diff; no escribe
    niri-settings.py apply ESTADO ID   escribe, solo si el diff sigue siendo ID
    niri-settings.py rollback          vuelve al archivo generado anterior

ESTADO es JSON: {"values": {id: valor}, "keys": {id: "Mod+X"}, "edge": "top"}.
Solo lleva lo que difiere de tu config: restablecer una fila es quitarla.
De tu config.kdl solo se añade, una vez, la línea del include.
"""
import difflib
import hashlib
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

_spec = importlib.util.spec_from_file_location(
    "binds", os.path.join(os.path.dirname(os.path.abspath(__file__)), "niri-binds.py"))
kdl = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(kdl)

CONFIG_HOME = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
NIRI = os.path.join(CONFIG_HOME, "niri")
CONFIG = os.path.join(NIRI, "config.kdl")
NAME = "shell-generated.kdl"
GENERATED = os.path.join(NIRI, NAME)
BACKUP = os.path.join(CONFIG_HOME, "niri-shell", "backup")
INCLUDE = f'include optional=true "{NAME}"'
HEADER = ("// Generado por niri-shell (Ajustes). No lo edites: se reescribe.\n"
          "// Para dejar de usarlo, borra la línea del include en config.kdl.\n")


# ---------- leer tu config ----------
def nodes_of(path, seen=frozenset()):
    """Todos los nodos, siguiendo include, sin contar el archivo generado."""
    real = os.path.realpath(path)
    if real in seen or os.path.basename(path) == NAME:
        return []
    try:
        with open(path, encoding="utf-8") as fh:
            nodes = kdl.parse(kdl.tokens(fh.read()))
    except FileNotFoundError:
        return []
    out = []
    for node in nodes:
        if node["name"] == "include":
            for target in kdl.args_of(node):
                out += nodes_of(os.path.join(os.path.dirname(path), os.path.expanduser(target)), seen | {real})
        else:
            out.append(node)
    return out


def find(nodes, *path):
    """Último nodo en esa ruta (las secciones repetidas se fusionan)."""
    found = None
    for node in nodes:
        if node["name"] != path[0]:
            continue
        hit = node if len(path) == 1 else find(node["children"], *path[1:])
        found = hit or found
    return found


def arg(nodes, *path, default=None):
    node = find(nodes, *path)
    args = kdl.args_of(node) if node else []
    return args[0] if args else default


def flag(nodes, *path):
    node = find(nodes, *path)
    return bool(node) and kdl.args_of(node)[:1] not in (["false"], ["#false"])


def num(text, default):
    try:
        value = float(text)
    except (TypeError, ValueError):
        return default
    return int(value) if value == int(value) else value


FRACTIONS = {"1/3": 0.33333, "1/2": 0.5, "2/3": 0.66667}
PRESETS = {"1/3 · 1/2 · 2/3": ["1/3", "1/2", "2/3"], "1/2 · 1": ["1/2", "1"], "solo 1/2": ["1/2"]}
CENTER = {"nunca": "never", "siempre": "always", "al desbordar": "on-overflow"}
CAPS = {"normal": "", "Ctrl": "ctrl:nocaps", "Esc": "caps:escape"}
ACCEL = {"plana": "flat", "adaptativa": "adaptive"}


def fraction_name(value):
    if value == 1:
        return "1"
    return next((n for n, v in FRACTIONS.items() if abs(v - value) < 0.01), f"{value:g}")


def base_values(n, edge):
    """Lo que dice tu config (o el valor de fábrica de niri), por id de fila."""
    presets = find(n, "layout", "preset-column-widths")
    preset = [fraction_name(num(kdl.args_of(c)[0], 0)) for c in presets["children"] if c["name"] == "proportion"] if presets else ["1/3", "1/2", "2/3"]
    radius = next((kdl.args_of(r)[0] for w in n if w["name"] == "window-rule" and not find(w["children"], "match")
                   for r in w["children"] if r["name"] == "geometry-corner-radius"), 0)
    caps = arg(n, "input", "keyboard", "xkb", "options", default="")
    idle = num(arg(n, "cursor", "hide-after-inactive-ms"), 0)
    return {
        "win.gaps": num(arg(n, "layout", "gaps"), 16),
        "win.rad": num(radius, 0),
        "win.csd": flag(n, "prefer-no-csd"),
        "win.ring": not find(n, "layout", "focus-ring", "off"),
        "win.ringw": num(arg(n, "layout", "focus-ring", "width"), 4),
        "win.shadow": bool(find(n, "layout", "shadow", "on")) and not find(n, "layout", "shadow", "off"),
        "win.strut": num(arg(n, "layout", "struts", edge), 0),
        "win.defw": fraction_name(num(arg(n, "layout", "default-column-width", "proportion"), 0.5)),
        "win.pre": next((k for k, v in PRESETS.items() if v == preset), " · ".join(preset)),
        "win.cen": next(k for k, v in CENTER.items() if v == arg(n, "layout", "center-focused-column", default="never")),
        "win.cen1": flag(n, "layout", "always-center-single-column"),
        "win.emp": flag(n, "layout", "empty-workspace-above-first"),
        "win.anim": not find(n, "animations", "off"),
        "win.slow": round(100 / num(arg(n, "animations", "slowdown"), 1)),
        "win.zoom": round(100 * num(arg(n, "overview", "zoom"), 0.5)),
        "win.ffm": flag(n, "input", "focus-follows-mouse"),
        "win.warp": flag(n, "input", "warp-mouse-to-focus"),
        "win.back": flag(n, "input", "workspace-auto-back-and-forth"),
        "win.hide": flag(n, "cursor", "hide-when-typing"),
        "win.idle": "nunca" if not idle else f"{idle // 1000} s",
        "in.lay": arg(n, "input", "keyboard", "xkb", "layout", default="us"),
        "in.caps": next((k for k, v in CAPS.items() if v == caps), caps),
        "in.del": num(arg(n, "input", "keyboard", "repeat-delay"), 600),
        "in.rate": num(arg(n, "input", "keyboard", "repeat-rate"), 25),
        "in.num": flag(n, "input", "keyboard", "numlock"),
        "in.perwin": "por ventana" if arg(n, "input", "keyboard", "track-layout") == "window" else "global",
        "ms.prof": next((k for k, v in ACCEL.items() if v == arg(n, "input", "mouse", "accel-profile")), "adaptativa"),
        "ms.sp": round(10 * num(arg(n, "input", "mouse", "accel-speed"), 0)),
        "ms.nat": flag(n, "input", "mouse", "natural-scroll"),
        "ms.left": flag(n, "input", "mouse", "left-handed"),
        "cu.th": arg(n, "cursor", "xcursor-theme", default="default"),
        "cu.sz": num(arg(n, "cursor", "xcursor-size"), 24),
    }


def binds_of(n):
    out = {}
    for block in (x for x in n if x["name"] == "binds"):
        for bind in block["children"]:
            if not bind["children"]:
                continue
            action = bind["children"][0]
            out[bind["name"].lower()] = {
                "key": bind["name"], "action": action["name"], "args": kdl.args_of(action),
                "title": bind["props"].get("hotkey-overlay-title") or "",
                "props": {k: v for k, v in bind["props"].items() if k != "hotkey-overlay-title"}}
    return out


# Fila de atajo -> (acción, texto que debe aparecer en sus argumentos, tecla preferida).
ACTIONS = {
    "k.term": ("spawn", None, "Mod+T"), "k.launch": ("spawn-sh", "call launcher toggle", "Mod+D"),
    "k.close": ("close-window", None, "Mod+Q"), "k.left": ("focus-column-left", None, "Mod+Left"),
    "k.right": ("focus-column-right", None, "Mod+Right"), "k.mvl": ("move-column-left", None, "Mod+Ctrl+Left"),
    "k.mvr": ("move-column-right", None, "Mod+Ctrl+Right"), "k.w": ("switch-preset-column-width", None, "Mod+R"),
    "k.max": ("maximize-column", None, "Mod+F"), "k.full": ("fullscreen-window", None, "Mod+Shift+F"),
    "k.cen": ("center-column", None, "Mod+C"), "k.float": ("toggle-window-floating", None, "Mod+V"),
    "k.ov": ("toggle-overview", None, "Mod+O"), "k.wd": ("focus-workspace-down", None, "Mod+U"),
    "k.wu": ("focus-workspace-up", None, "Mod+I"), "k.cd": ("move-column-to-workspace-down", None, "Mod+Ctrl+U"),
    "k.cu": ("move-column-to-workspace-up", None, "Mod+Ctrl+I"),
    "k.ai": ("spawn-sh", "toggle side:chat", "Mod+A"), "k.clip": ("spawn-sh", "toggle clip", "Mod+Alt+V"),
    "k.wall": ("spawn-sh", "toggle walls", "Mod+Alt+W"), "k.game": ("spawn-sh", "toggle games", "Mod+G"),
    "k.dnd": ("spawn-sh", "call notifs dnd", "Mod+N"), "k.lock": ("spawn", "lock", "Super+Alt+L"),
    "k.help": ("spawn-sh", "toggle keys", "Mod+Shift+Slash"), "k.shot": ("screenshot", None, "Print"),
    "k.reg": ("spawn-sh", "toggle shot", "Mod+Shift+S"), "k.quit": ("quit", None, "Mod+Shift+E"),
}
TERMINALS = ("kitty", "alacritty", "foot", "wezterm", "ghostty")
SHELL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IPC = f"qs ipc -p {SHELL.replace(os.path.expanduser('~'), '~', 1)} call "
# Para asignar una acción del shell que todavía no tiene atajo.
MISSING = {
    "k.ai": ["spawn-sh", [IPC + "panels toggle side:chat"], "Chat IA"],
    "k.game": ["spawn-sh", [IPC + "panels toggle games"], "Menú de juegos"],
    "k.dnd": ["spawn-sh", [IPC + "notifs dnd"], "No molestar"],
}


def row_binds(binds):
    """{id de fila: atajo de tu config que hace eso}."""
    out = {}
    for rid, (action, needle, preferred) in ACTIONS.items():
        matches = [b for b in binds.values() if b["action"] == action
                   and (needle is None or any(needle in a for a in b["args"]))
                   and (rid != "k.term" or b["args"][:1] and b["args"][0] in TERMINALS)]
        if matches:
            out[rid] = next((b for b in matches if b["key"].lower() == preferred.lower()), matches[0])
    return out


def read_all(edge="top"):
    n = nodes_of(CONFIG)
    binds = binds_of(n)
    rows = row_binds(binds)
    keys = {rid: rows[rid]["key"] if rid in rows else "" for rid in [*rows, *MISSING]}
    spawns = [" ".join(kdl.args_of(x)) for x in n if x["name"] in ("spawn-at-startup", "spawn-sh-at-startup")]
    applied = ""
    try:
        with open(GENERATED, encoding="utf-8") as fh:
            applied = fh.read()
    except FileNotFoundError:
        pass
    included = any(x["name"] == "include" and NAME in kdl.args_of(x) for x in raw_nodes())
    return {"values": base_values(n, edge), "keys": keys, "spawns": spawns, "applied": bool(applied) and included,
            "canRollback": os.path.exists(GENERATED + ".prev"),
            "binds": [{"key": b["key"], "title": b["title"] or " ".join([b["action"], *b["args"]])} for b in binds.values()]}


def raw_nodes():
    try:
        with open(CONFIG, encoding="utf-8") as fh:
            return kdl.parse(kdl.tokens(fh.read()))
    except FileNotFoundError:
        return []


# ---------- generar ----------
def q(text):
    return json.dumps(str(text), ensure_ascii=False)


def block(name, lines, indent=""):
    if not lines:
        return []
    return [f"{indent}{name} {{", *[f"{indent}    {line}" for line in lines], f"{indent}}}"]


def render(state, n):
    edge = state.get("edge", "top")
    base = base_values(n, edge)
    v = {k: val for k, val in state.get("values", {}).items() if k in base and val != base[k]}
    out = []

    # Indicadores sin sintaxis para apagarse: solo se pueden encender.
    def on(key, name):
        return [name] if v.get(key) is True else []

    def onoff(key, name):
        return [name if v[key] else f"{name} false"] if key in v else []

    layout = []
    if "win.gaps" in v:
        layout.append(f"gaps {int(v['win.gaps'])}")
    ring = ([("on" if v["win.ring"] else "off")] if "win.ring" in v else []) + ([f"width {int(v['win.ringw'])}"] if "win.ringw" in v else [])
    layout += block("focus-ring", ring)
    if "win.shadow" in v:
        layout += block("shadow", ["on" if v["win.shadow"] else "off"])
    if "win.strut" in v:
        # struts no se fusiona: hay que repetir los otros lados.
        sides = {s: num(arg(n, "layout", "struts", s), 0) for s in ("left", "right", "top", "bottom")}
        sides[edge] = int(v["win.strut"])
        layout += block("struts", [f"{s} {x}" for s, x in sides.items() if x])
    if "win.defw" in v:
        layout += block("default-column-width", [f"proportion {FRACTIONS[v['win.defw']]}"])
    if "win.pre" in v:
        layout += block("preset-column-widths", [f"proportion {FRACTIONS.get(x, 1.0)}" for x in PRESETS[v["win.pre"]]])
    if "win.cen" in v:
        layout.append(f"center-focused-column {q(CENTER[v['win.cen']])}")
    layout += onoff("win.cen1", "always-center-single-column") + onoff("win.emp", "empty-workspace-above-first")
    out += block("layout", layout)

    if "win.rad" in v:
        rule = [f"geometry-corner-radius {int(v['win.rad'])}", "clip-to-geometry true"]
        # No pisar tus reglas que fijan otro radio para apps concretas (juegos).
        for w in n:
            if w["name"] == "window-rule" and find(w["children"], "geometry-corner-radius"):
                for m in (c for c in w["children"] if c["name"] == "match"):
                    rule.insert(0, "exclude " + " ".join(f"{k}={q(x)}" for k, x in m["props"].items()))
        out += block("window-rule", rule)

    out += onoff("win.csd", "prefer-no-csd")

    anim = ([("on" if v["win.anim"] else "off")] if "win.anim" in v else []) + ([f"slowdown {100 / v['win.slow']:.2f}"] if "win.slow" in v else [])
    out += block("animations", anim)
    if "win.zoom" in v:
        out += block("overview", [f"zoom {v['win.zoom'] / 100:.2f}"])

    keyboard = []
    xkb = ([f"layout {q(v['in.lay'])}"] if "in.lay" in v else []) + ([f"options {q(CAPS[v['in.caps']])}"] if "in.caps" in v else [])
    keyboard += block("xkb", xkb)
    if "in.del" in v:
        keyboard.append(f"repeat-delay {int(v['in.del'])}")
    if "in.rate" in v:
        keyboard.append(f"repeat-rate {int(v['in.rate'])}")
    keyboard += onoff("in.num", "numlock")
    if "in.perwin" in v:
        keyboard.append(f"track-layout {q('window' if v['in.perwin'] == 'por ventana' else 'global')}")
    inp = block("keyboard", keyboard)
    if any(k.startswith("ms.") for k in v):
        # mouse no se fusiona: se escribe entero.
        m = {k: v.get(k, base[k]) for k in ("ms.prof", "ms.sp", "ms.nat", "ms.left")}
        lines = [f"accel-profile {q(ACCEL[m['ms.prof']])}", f"accel-speed {m['ms.sp'] / 10:.1f}"]
        lines += ["natural-scroll"] if m["ms.nat"] else []
        lines += ["left-handed"] if m["ms.left"] else []
        for extra in (find(n, "input", "mouse") or {"children": []})["children"]:
            if extra["name"] not in ("accel-profile", "accel-speed", "natural-scroll", "left-handed"):
                lines.append(" ".join([extra["name"], *[q(a) if not a.replace(".", "").isdigit() else a for a in kdl.args_of(extra)]]))
        inp += block("mouse", lines)
    inp += on("win.ffm", "focus-follows-mouse") + on("win.warp", "warp-mouse-to-focus")
    inp += onoff("win.back", "workspace-auto-back-and-forth")
    out += block("input", inp)

    cursor = onoff("win.hide", "hide-when-typing")
    if "win.idle" in v and v["win.idle"] != "nunca":
        cursor.append(f"hide-after-inactive-ms {int(v['win.idle'].split()[0]) * 1000}")
    if "cu.th" in v:
        cursor.append(f"xcursor-theme {q(v['cu.th'])}")
    if "cu.sz" in v:
        cursor.append(f"xcursor-size {int(v['cu.sz'])}")
    out += block("cursor", cursor)

    # Aplicaciones de inicio que el shell gestiona (las tuyas no se tocan).
    delay = str(state.get("delay", "")).split()[:1]
    wait = f"sleep {int(delay[0])}; " if delay and delay[0].isdigit() else ""
    for app in state.get("startup", []):
        if app in STARTUP:
            out.append(f"spawn-sh-at-startup {q(wait + 'exec ' + STARTUP[app])}")

    out += render_binds(state.get("keys", {}), binds_of(n))
    return HEADER + "\n" + "\n".join(out) + "\n"


STARTUP = {"st.steam": "steam -silent", "st.disc": "discord --start-minimized", "st.wech": "wechat", "st.spot": "spotify"}


def combo(key):
    """Forma canónica para comparar: mismo orden de modificadores, Super = Mod."""
    *mods, last = key.lower().split("+")
    return "+".join(sorted("mod" if m in ("super", "win") else m for m in mods) + [last])


def render_binds(wanted, binds):
    rows = row_binds(binds)
    moves = {}
    for rid, key in wanted.items():
        old = rows.get(rid)
        if not key or (old and combo(old["key"]) == combo(key)):
            continue
        if old:
            moves[rid] = (key, old["key"], old["action"], old["args"], old["title"], old["props"])
        elif rid in MISSING:
            action, args, title = MISSING[rid]
            moves[rid] = (key, "", action, args, title, {})
    taken = {combo(m[0]) for m in moves.values()}
    if len(taken) != len(moves):
        raise ValueError("dos filas usan la misma combinación")
    freed = {combo(m[1]) for m in moves.values() if m[1]}
    for key in (m[0] for m in moves.values()):
        clash = next((b for b in binds.values() if combo(b["key"]) == combo(key) and combo(b["key"]) not in freed), None)
        if clash:
            raise ValueError(f"{key} ya lo usa «{clash['title'] or clash['action']}»")
    lines = []
    for key, old, action, args, title, props in moves.values():
        if not all(c.isalnum() or c in "+_" for c in key):
            raise ValueError("combinación no válida: " + key)
        head = key + "".join(f" {k}={v if v in ('true', 'false') or str(v).isdigit() else q(v)}" for k, v in props.items())
        if title:
            head += f" hotkey-overlay-title={q(title)}"
        body = " ".join([action, *[a if a.isdigit() else q(a) for a in args]])
        lines.append(f"{head} {{ {body}; }}")
    # niri no permite quitar un atajo desde un include: la tecla vieja se anula.
    for move in moves.values():
        if move[1] and combo(move[1]) not in taken:
            lines.append(f'{move[1]} hotkey-overlay-title=null {{ spawn "true"; }}')
    return block("binds", lines)


# ---------- validar, escribir ----------
def read_text(path):
    try:
        with open(path, encoding="utf-8") as fh:
            return fh.read()
    except FileNotFoundError:
        return ""


def with_include(config):
    if any(x["name"] == "include" and NAME in kdl.args_of(x) for x in kdl.parse(kdl.tokens(config))):
        return config
    return config.rstrip("\n") + f"\n\n// Ajustes hechos desde niri-shell (al final, para que ganen).\n{INCLUDE}\n"


def validate(config_text, generated_text):
    """niri validate sobre una copia: tu carpeta real no se toca."""
    with tempfile.TemporaryDirectory() as tmp:
        for name in os.listdir(NIRI) if os.path.isdir(NIRI) else []:
            src = os.path.join(NIRI, name)
            if name.endswith(".kdl") and os.path.isfile(src):
                shutil.copy(src, os.path.join(tmp, name))
        for name, text in (("config.kdl", config_text), (NAME, generated_text)):
            with open(os.path.join(tmp, name), "w", encoding="utf-8") as fh:
                fh.write(text)
        done = subprocess.run(["niri", "validate", "-c", os.path.join(tmp, "config.kdl")],
                              capture_output=True, text=True, timeout=20)
        return done.returncode == 0, (done.stderr or done.stdout).strip().replace(tmp, "~/.config/niri")


def diff(name, old, new):
    return "".join(difflib.unified_diff(old.splitlines(True), new.splitlines(True), f"a/{name}", f"b/{name}"))


def plan(state):
    config = read_text(CONFIG)
    if not config:
        raise ValueError("no existe " + CONFIG)
    old = read_text(GENERATED)
    new = render(state, nodes_of(CONFIG))
    new_config = with_include(config)
    # Nada que ajustar y nunca se aplicó: no hay por qué crear el archivo.
    if not old and new.strip() == HEADER.strip():
        return {"ok": True, "pending": False, "diff": "", "id": "", "message": ""}
    text = diff(NAME, old, new) + diff("config.kdl", config, new_config)
    ok, message = validate(new_config, new)
    return {"ok": ok, "pending": bool(text), "diff": text, "message": "" if ok else message,
            "id": hashlib.sha256((new + new_config).encode()).hexdigest()[:16], "_new": new, "_config": new_config}


def write(path, text):
    """Sigue enlaces (config.kdl puede vivir en un repo) y conserva el modo."""
    real = os.path.realpath(path)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(real), prefix=".niri-shell-")
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        fh.write(text)
    os.chmod(tmp, os.stat(real).st_mode & 0o777 if os.path.exists(real) else 0o644)
    os.replace(tmp, real)


def backup():
    folder = os.path.join(BACKUP, time.strftime("niri-%Y%m%d-%H%M%S"))
    os.makedirs(folder, exist_ok=True)
    for path in (CONFIG, GENERATED):
        if os.path.exists(path):
            shutil.copy(path, folder)
    return folder


def apply(state, expected):
    result = plan(state)
    if not result["ok"]:
        return {"ok": False, "message": "niri validate falló: " + result["message"]}
    if result["id"] != expected:
        return {"ok": False, "message": "Algo cambió desde que viste el diff; revísalo de nuevo"}
    folder = backup()
    write(GENERATED + ".prev", read_text(GENERATED) or HEADER)
    write(GENERATED, result["_new"])
    if result["_config"] != read_text(CONFIG):
        write(CONFIG, result["_config"])
    return {"ok": True, "message": "Aplicado. Copia en " + folder.replace(os.path.expanduser("~"), "~", 1)}


def rollback():
    previous = read_text(GENERATED + ".prev")
    if not previous:
        return {"ok": False, "message": "No hay un estado anterior"}
    ok, message = validate(with_include(read_text(CONFIG)), previous)
    if not ok:
        return {"ok": False, "message": "El anterior ya no valida: " + message}
    current = read_text(GENERATED)
    backup()
    write(GENERATED, previous)
    write(GENERATED + ".prev", current)
    return {"ok": True, "message": "Restaurado el anterior"}


def main(argv):
    command = argv[0] if argv else ""
    try:
        if command == "read":
            out = read_all(argv[1] if len(argv) > 1 else "top")
        elif command == "plan" and len(argv) == 2:
            out = {k: v for k, v in plan(json.loads(argv[1])).items() if not k.startswith("_")}
        elif command == "apply" and len(argv) == 3:
            out = apply(json.loads(argv[1]), argv[2])
        elif command == "rollback":
            out = rollback()
        else:
            print(__doc__, file=sys.stderr)
            return 2
    except (ValueError, KeyError, OSError, subprocess.TimeoutExpired) as error:
        out = {"ok": False, "pending": True, "diff": "", "id": "", "message": str(error)}
    print(json.dumps(out, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
