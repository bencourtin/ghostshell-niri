#!/usr/bin/env python3
"""Lee los `binds` de la config de niri, siguiendo sus `include`, e imprime JSON.

Uso: niri-binds.py [ruta/config.kdl]
Salida: {"path": ..., "binds": [{"key", "title", "action", "args"}], "warnings": []}

Solo lee. Un atajo posterior con la misma combinación reemplaza al anterior, y
`hotkey-overlay-title=null` lo oculta, igual que en la ventana de atajos de niri.
"""
import json
import os
import re
import sys

# Tokens de KDL que hacen falta aquí. Los comentarios de bloque se tratan aparte
# porque en KDL se pueden anidar.
TOKEN = re.compile(r'''
    (?P<space>[ \t\r﻿]+|\\[ \t]*(?://[^\n]*)?\n)
  | (?P<line>//[^\n]*)
  | (?P<block>/\*)
  | (?P<skip>/-)
  | (?P<raw>r?(?P<hashes>\#+)"(?P<rawbody>.*?)"(?P=hashes)|r"(?P<rawplain>[^"]*)")
  | (?P<string>"(?:\\.|[^"\\])*")
  | (?P<punct>[{};=\n])
  | (?P<word>(?:(?!//|/\*)[^\s{};="])+)
''', re.X | re.S)

ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "b": "\b", "f": "\f", "s": " "}


def unescape(body):
    def one(m):
        if m.group(1):
            return chr(int(m.group(1), 16))
        return ESCAPES.get(m.group(2), m.group(2))
    return re.sub(r"\\(?:u\{([0-9a-fA-F]+)\}|(.))", one, body, flags=re.S)


def tokens(text):
    """Pares (tipo, valor): tipo es 'str', 'word', 'skip' o el signo mismo."""
    i = 0
    while i < len(text):
        m = TOKEN.match(text, i)
        if not m:
            raise ValueError("no se entiende la línea %d" % (text.count("\n", 0, i) + 1))
        i = m.end()
        kind = m.lastgroup
        if kind == "block":
            depth = 1
            while depth:
                n = re.compile(r"/\*|\*/").search(text, i)
                if not n:
                    raise ValueError("comentario /* sin cerrar")
                depth += 1 if n.group() == "/*" else -1
                i = n.end()
        elif kind in ("raw", "hashes", "rawbody", "rawplain"):
            body = m.group("rawbody")
            yield "str", body if body is not None else m.group("rawplain")
        elif kind == "string":
            yield "str", unescape(m.group()[1:-1])
        elif kind == "punct":
            yield m.group(), m.group()
        elif kind in ("skip", "word"):
            yield kind, m.group()


def parse(stream, inner=False):
    """Lista de nodos {name, args, props, children} hasta la '}' que cierra."""
    nodes = []
    node = None
    skip_node = skip_entry = False
    for kind, value in stream:
        if kind in ("\n", ";"):
            node = None
        elif kind == "}":
            if not inner:
                raise ValueError("sobra una '}'")
            return nodes
        elif kind == "skip":
            if node is None:
                skip_node = True
            else:
                skip_entry = True
        elif kind == "{":
            if node is None:
                raise ValueError("'{' sin nombre de nodo")
            children = parse(stream, True)
            if not skip_entry:
                node["children"] = children
            skip_entry = False
        elif kind == "=":
            # La palabra anterior no era un argumento sino el nombre de una propiedad.
            if node is None:
                raise ValueError("'=' suelto")
            name = node["pending"].pop()[1] if node["pending"] else None
            vkind, v = next(stream)
            if skip_entry or name is None:
                skip_entry = False
            else:
                node["props"][name] = None if vkind == "word" and v in ("null", "#null") else v
        elif node is None:
            node = {"name": value, "args": [], "props": {}, "children": [], "pending": []}
            if not skip_node:
                nodes.append(node)
            skip_node = False
        elif skip_entry:
            skip_entry = False
        else:
            node["pending"].append((kind, value))
    if inner:
        raise ValueError("falta una '}'")
    return nodes


def args_of(node):
    return [v for _, v in node["pending"]]


def load(path, binds, warnings, seen, optional=False):
    real = os.path.realpath(path)
    if real in seen:
        return
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
        nodes = parse(tokens(text))
    except FileNotFoundError:
        if not optional:
            warnings.append("falta " + path)
        return
    except (OSError, ValueError, StopIteration, RecursionError) as error:
        warnings.append("%s: %s" % (os.path.basename(path), error))
        return
    seen = seen | {real}
    for node in nodes:
        if node["name"] == "include":
            for target in args_of(node):
                target = os.path.expanduser(target)
                # Las rutas relativas parten del archivo que hace el include.
                load(os.path.join(os.path.dirname(path), target), binds, warnings, seen,
                     node["props"].get("optional") in ("true", "#true"))
        elif node["name"] == "binds":
            for bind in node["children"]:
                key = bind["name"]
                if not bind["children"]:
                    continue
                action = bind["children"][0]
                binds.pop(key.lower(), None)
                if "hotkey-overlay-title" in bind["props"] and bind["props"]["hotkey-overlay-title"] is None:
                    continue
                binds[key.lower()] = {
                    "key": key,
                    "title": bind["props"].get("hotkey-overlay-title", ""),
                    "action": action["name"],
                    "args": args_of(action),
                }


def default_path():
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    return os.environ.get("NIRI_CONFIG") or os.path.join(config, "niri", "config.kdl")


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else default_path()
    found, problems = {}, []
    load(path, found, problems, frozenset())
    json.dump({"path": path, "binds": list(found.values()), "warnings": problems}, sys.stdout, ensure_ascii=False)
