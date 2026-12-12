# niri-shell

Shell de escritorio personal hecho con Quickshell sobre niri.
Referencia visual: `mockup.dc.html` (y el artifact enlazado en `HANDOFF.md`).

Probado con **Quickshell 0.3.2**, **niri 26.04** y **matugen 4.2.0**.

## Ejecutar

```sh
qs -p ~/proyectos/niri-shell                       # el shell
NIRI_SHELL_PREVIEW=1 qs -p ~/proyectos/niri-shell  # con la vista de tema abierta
qs ipc -p ~/proyectos/niri-shell call dev preview  # abrir/cerrar la vista
```

No hace falta enlazarlo a `~/.config/quickshell`: corre desde esta carpeta y
convive con cualquier otro shell.

## Estructura

```
shell.qml              entrada: carga los servicios (y la vista de desarrollo)
services/Config.qml    ajustes del usuario  -> ~/.config/niri-shell/config.json
services/Theme.qml     colores, fuentes, medidas, animaciones (único origen)
scripts/theme.sh       corre matugen con la config de abajo
matugen/               config propia de matugen + plantilla de colors.json
dev/ThemePreview.qml   ventana para revisar el tema (no es parte del shell)
docs/                  notas de diseño y del pipeline
```

## Archivos fuera del repo

| Archivo | Qué es |
|---|---|
| `~/.config/niri-shell/config.json` | ajustes; se crea solo con los valores por defecto |
| `~/.local/state/niri-shell/colors.json` | paleta generada por matugen (no editar) |

## Dependencias

- `quickshell`, `niri`, `matugen`
- Fuentes: Space Grotesk (en `~/.local/share/fonts`, de Google Fonts, licencia OFL),
  JetBrainsMono Nerd Font, Noto Sans CJK (`noto-fonts-cjk`)

## Hitos

1. ✅ Esqueleto, singleton `Theme`, archivo de config, pipeline de matugen
2. Barra con las cinco islas
3. Centro de control y menú de apagado
4. Notificaciones, dashboard central, media, clima
5. Ajustes (incluye almacenamiento)
6. Chat IA

Detalle del hito 1: [docs/tema.md](docs/tema.md).
