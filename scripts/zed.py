#!/usr/bin/env python3
"""Tema de Zed con los colores del fondo de pantalla.

    zed.py build   arma ~/.config/zed/themes/matugen.json con la paleta de matugen
    zed.py off     borra ese archivo (solo si lo generó este script)

Zed vigila su carpeta de temas: al reescribir el archivo cambia de color sin
reiniciarse. Este script nunca toca settings.json; el tema se elige en Zed.

Salen cuatro temas: Matugen Dark y Light (vidrio) y sus versiones Solid.
"""
import json
import os
import sys
from pathlib import Path

HOME = Path.home()
AUTHOR = "niri-shell"
palette = HOME / ".local/state/niri-shell/zed-colors.json"
theme = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "zed/themes/matugen.json"

# Colores del código y de git, los de la maqueta (zed.dc.html). Van fijos: pasados
# por el esquema del fondo, el naranja se confundía con el rojo de error.
CODE = {
    "dark": {"blue": "#7fd4e6", "green": "#9be08a", "orange": "#ffb08a", "yellow": "#e3c54a"},
    "light": {"blue": "#00658a", "green": "#2f6b22", "orange": "#9a4a12", "yellow": "#6f5d00"},
}


def style(c, light, glass):
    def a(name, opacity):               # color con opacidad, #rrggbbaa
        return f"{c[name]}{round(opacity * 255):02x}"

    def pane(name, opacity):            # fondos: translúcidos solo en vidrio
        return a(name, opacity) if glass else c[name]

    # Las capas se suman: la ventana pone casi toda la opacidad (0.60, como
    # kitty) y encima cada panel solo tiñe un poco. En claro hace falta más.
    window = 0.78 if light else 0.60
    tint = 0.40 if light else 0.25
    clear = "#00000000"
    ac = "primary"
    out = {
        "background.appearance": "blurred" if glass else "opaque",
        "background": pane("surface", window),
        "surface.background": pane("surface_container", tint),
        # Menús y paleta flotan sobre texto: siempre opacos.
        "elevated_surface.background": c["surface_container_high"],
        "panel.background": pane("surface_container", tint),
        "panel.overlay_background": c["surface_container"],
        "panel.overlay_hover": c["surface_container_high"],
        "panel.focused_border": a(ac, 0.5),
        "panel.indent_guide": a(ac, 0.16),
        "panel.indent_guide_active": a(ac, 0.5),
        "panel.indent_guide_hover": a(ac, 0.35),
        # Zed no pinta el fondo de la ventana detrás de estas dos barras.
        "title_bar.background": pane("surface", window),
        "title_bar.inactive_background": pane("surface", window),
        "status_bar.background": pane("surface", window),
        "tab_bar.background": clear if glass else c["surface"],
        "tab.active_background": a(ac, 0.20),
        "tab.inactive_background": clear,
        "toolbar.background": clear,
        "pane_group.border": a(ac, 0.25),
        "pane.focused_border": a(ac, 0.5),
        "border": a(ac, 0.25),
        "border.variant": a(ac, 0.16),
        "border.focused": c[ac],
        "border.selected": a(ac, 0.6),
        "border.disabled": a("outline", 0.3),
        "border.transparent": clear,

        "text": c["on_surface"],
        "text.muted": c["on_surface_variant"],
        "text.placeholder": a("on_surface_variant", 0.8),
        "text.disabled": a("on_surface_variant", 0.55),
        "text.accent": c[ac],
        "icon": c["on_surface"],
        "icon.muted": c["on_surface_variant"],
        "icon.placeholder": a("on_surface_variant", 0.8),
        "icon.disabled": a("on_surface_variant", 0.55),
        "icon.accent": c[ac],
        "link_text.hover": c[ac],

        "element.background": a(ac, 0.14),
        "element.hover": a(ac, 0.21),
        "element.active": a(ac, 0.32),
        "element.selected": a(ac, 0.28),
        "element.disabled": a("outline", 0.12),
        "ghost_element.background": clear,
        "ghost_element.hover": a(ac, 0.14),
        "ghost_element.active": a(ac, 0.28),
        "ghost_element.selected": a(ac, 0.20),
        "ghost_element.disabled": clear,
        "drop_target.background": a(ac, 0.25),

        "editor.background": pane("surface_container_low", tint),
        "editor.gutter.background": clear if glass else c["surface_container_low"],
        "editor.subheader.background": c["surface_container"],
        "editor.foreground": c["on_surface"],
        "editor.line_number": a("on_surface_variant", 0.7),
        "editor.active_line_number": c[ac],
        "editor.hover_line_number": c["on_surface"],
        "editor.active_line.background": a(ac, 0.12),
        "editor.highlighted_line.background": a(ac, 0.18),
        "editor.invisible": a("on_surface_variant", 0.4),
        "editor.wrap_guide": a(ac, 0.16),
        "editor.active_wrap_guide": a(ac, 0.3),
        "editor.indent_guide": a(ac, 0.16),
        "editor.indent_guide_active": a(ac, 0.5),
        "editor.document_highlight.read_background": a(ac, 0.18),
        "editor.document_highlight.write_background": a(ac, 0.28),
        "editor.document_highlight.bracket_background": a(ac, 0.28),
        "search.match_background": a("yellow", 0.30),
        "search.active_match_background": a("orange", 0.50),

        "scrollbar.thumb.background": a(ac, 0.25),
        "scrollbar.thumb.hover_background": a(ac, 0.45),
        "scrollbar.thumb.active_background": a(ac, 0.6),
        "scrollbar.thumb.border": clear,
        "scrollbar.track.background": clear,
        "scrollbar.track.border": clear,
        "minimap.thumb.background": a(ac, 0.16),
        "minimap.thumb.hover_background": a(ac, 0.26),
        "minimap.thumb.active_background": a(ac, 0.36),
        "minimap.thumb.border": clear,
        "terminal.background": pane("surface_container_low", tint),
        "terminal.foreground": c["on_surface"],
        "terminal.bright_foreground": c["on_surface"],
        "terminal.dim_foreground": c["on_surface_variant"],
        "version_control.added": c["green"],
        "version_control.modified": c["yellow"],
        "version_control.deleted": c["error"],
    }
    # Los 16 colores de la terminal. En claro, «blanco» debe seguir leyéndose.
    ansi = {"red": "error", "green": "green", "yellow": "yellow", "blue": "blue",
            "magenta": "tertiary", "cyan": "secondary"}
    ansi["black"], ansi["white"] = ("on_surface", "on_surface_variant") if light else ("outline", "on_surface")
    for name, key in ansi.items():
        out[f"terminal.ansi.{name}"] = c[key]
        out[f"terminal.ansi.bright_{name}"] = c[key]
        out[f"terminal.ansi.dim_{name}"] = a(key, 0.7)
    # Estados: el color, su fondo suave y su borde.
    states = {"error": "error", "deleted": "error", "conflict": "orange", "warning": "yellow",
              "modified": "yellow", "created": "green", "success": "green", "info": "blue",
              "renamed": "blue", "hint": "on_surface_variant", "predictive": "on_surface_variant",
              "ignored": "outline", "hidden": "outline", "unreachable": "outline"}
    for name, key in states.items():
        out[name] = c[key]
        # El fondo se usa en globos con texto: opaco, no translúcido.
        out[f"{name}.background"] = c["surface_container_high"]
        out[f"{name}.border"] = a(key, 0.4)
    out["accents"] = [c[k] for k in ("primary", "blue", "green", "yellow", "orange", "tertiary")]
    out["players"] = [{"cursor": c[k], "background": c[k], "selection": a(k, 0.25)}
                      for k in ("primary", "blue", "orange", "green", "tertiary", "yellow")]

    # Código, como la maqueta: palabra clave = acento, tipo azul, texto verde,
    # número naranja, función amarilla, comentario apagado en cursiva.
    groups = {
        "primary": "keyword tag boolean",
        "blue": "type constructor enum variant attribute namespace",
        "green": "string text.literal",
        "orange": "number constant string.escape string.regex string.special string.special.symbol",
        "yellow": "function label",
        "on_surface": "variable variable.special property primary embedded operator title",
        "on_surface_variant": "punctuation punctuation.bracket punctuation.delimiter punctuation.list_marker punctuation.special",
    }
    syntax = {token: {"color": c[key]} for key, tokens in groups.items() for token in tokens.split()}
    syntax["keyword"]["font_weight"] = 700
    syntax["title"]["font_weight"] = 700
    for token in ("comment", "comment.doc", "hint", "predictive"):
        syntax[token] = {"color": c["on_surface_variant"], "font_style": "italic"}
    syntax["link_text"] = syntax["link_uri"] = {"color": c[ac]}
    syntax["emphasis"] = {"font_style": "italic"}
    syntax["emphasis.strong"] = {"font_weight": 700}
    out["syntax"] = syntax
    return out


def rgb(color):
    return [int(color[i:i + 2], 16) for i in (1, 3, 5)]


def distinct(c):
    """Si el acento se parece a un color del código, ese pasa a ser el terciario."""
    near = lambda k: sum((x - y) ** 2 for x, y in zip(rgb(c[k]), rgb(c["primary"]))) < 70 ** 2
    return {k: c["tertiary"] if k in ("blue", "green", "orange", "yellow") and near(k) else v
            for k, v in c.items()}


def build():
    colors = {mode: distinct(c | CODE[mode]) for mode, c in json.loads(palette.read_text()).items()}
    themes = [{"name": f"Matugen {mode.title()}{'' if glass else ' Solid'}", "appearance": mode,
               "style": style(colors[mode], mode == "light", glass)}
              for glass in (True, False) for mode in ("dark", "light")]
    data = {"$schema": "https://zed.dev/schema/themes/v0.2.0.json", "name": "Matugen",
            "author": AUTHOR, "themes": themes}
    theme.parent.mkdir(parents=True, exist_ok=True)
    # Escribir aparte y renombrar: Zed nunca lee un tema a medias.
    tmp = theme.with_name(".matugen.tmp")
    tmp.write_text(json.dumps(data, indent=2) + "\n")
    os.replace(tmp, theme)


def off():
    try:
        mine = json.loads(theme.read_text()).get("author") == AUTHOR
    except (OSError, ValueError, AttributeError):
        return
    if mine:
        theme.unlink()


if __name__ == "__main__":
    actions = {"build": build, "off": off}
    if len(sys.argv) != 2 or sys.argv[1] not in actions:
        sys.exit(__doc__)
    actions[sys.argv[1]]()
