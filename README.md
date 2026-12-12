# niri-shell

Shell de escritorio personal hecho con Quickshell sobre niri.
Referencia visual: `mockup.dc.html` (y el artifact enlazado en `HANDOFF.md`).

Probado con **Quickshell 0.3.2**, **niri 26.04** y **matugen 4.2.0**.

## Ejecutar

```sh
qs -p ~/proyectos/niri-shell                       # el shell
qs -p ~/proyectos/niri-shell/preview.qml           # solo el tema, sin servicios de sesión
qs ipc -p ~/proyectos/niri-shell call dev preview  # abrir/cerrar la vista
```

No hace falta enlazarlo a `~/.config/quickshell`: corre desde esta carpeta y
la vista de tema puede ejecutarse junto al shell de la sesión.

## Estructura

```
shell.qml              entrada: una barra por monitor (+ vista de desarrollo)
bar/                   la barra y sus islas laterales
island/                isla dinámica central y dashboard (Resumen, Media, Rendimiento, Dev)
side/                  panel lateral (Avisos, Apps, Clima, Chat IA)
settings/              ventana de Ajustes (9 secciones)
panels/                centro de control y menú de apagado (y su ventana)
components/            piezas reutilizables (Glass, Island, BarButton, Icon, Tooltip...)
services/Config.qml    ajustes del usuario  -> ~/.config/niri-shell/config.json
services/Theme.qml     colores, fuentes, medidas, animaciones (único origen)
services/Niri.qml      escritorios y ventanas (event-stream de niri)
services/Media.qml     reproductor MPRIS activo
services/Audio.qml     volumen de la salida por defecto (PipeWire)
services/Network.qml   estado de red (NetworkManager)
services/Sensors.qml   temperatura de la CPU
services/Brightness.qml brillo del monitor por DDC/CI (ddcutil)
services/Toggles.qml   cafeína y luz nocturna (wlsunset)
services/Panels.qml    qué panel está abierto (+ IPC "panels")
services/IslandState.qml estado de la isla dinámica (+ IPC "island")
services/Notifs.qml    servidor de notificaciones (+ IPC "notifs")
services/Weather.qml   clima de dos ciudades (Open-Meteo)
services/SysStats.qml  CPU, RAM, disco, GPU, tiempo encendido
services/DevInfo.qml   git, Docker, puertos serie, Ollama
services/Cava.qml      niveles de audio para el visualizador
services/Apps.qml      apps instaladas y su uso
services/Session.qml   usuario, equipo, avatar, versión de niri
services/Idle.qml      bloqueo y suspensión por inactividad
services/Storage.qml   uso del disco y modelos de IA
services/Display.qml   escala de los monitores (niri msg output)
services/Wallpapers.qml fondos de la carpeta y cómo aplicarlos
scripts/hf-rm.sh       borra un modelo de Hugging Face y sus pesos exclusivos
scripts/nostdin.sh     ejecuta un comando con stdin cerrado (para codex exec)
services/Chat.qml      chat con Claude (claude -p) y ChatGPT (codex exec) (+ IPC "chat")
cava/config            config de cava (salida raw para el visualizador)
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
- `ddcutil` (brillo), `wlsunset` (luz nocturna), el bloqueo `qs -c lock` del rice
- `cava` (visualizador), `nvidia-smi`, `docker`, `udevadm` (pestaña Dev; opcionales)
- `claude` (Claude Code) y `codex` (openai-codex, con `codex login`) para el chat
- el script de fondos del rice (`~/.config/hypr/scripts/wallpaper.sh`), `alacritty` (ver registros)
- Fuentes: Space Grotesk (en `~/.local/share/fonts`, de Google Fonts, licencia OFL),
  JetBrainsMono Nerd Font, Noto Sans CJK (`noto-fonts-cjk`)

## Hitos

1. ✅ Esqueleto, singleton `Theme`, archivo de config, pipeline de matugen
2. ✅ Barra con las cinco islas
3. ✅ Centro de control y menú de apagado
4. ✅ Notificaciones, dashboard central, media, clima
5. ✅ Ajustes (incluye almacenamiento)
6. ✅ Chat IA (Claude y ChatGPT)

Detalle: [docs/tema.md](docs/tema.md) (hito 1), [docs/barra.md](docs/barra.md) (hito 2),
[docs/centro-de-control.md](docs/centro-de-control.md) (hito 3),
[docs/isla-y-paneles.md](docs/isla-y-paneles.md) (hito 4),
[docs/ajustes.md](docs/ajustes.md) (hito 5),
[docs/chat-ia.md](docs/chat-ia.md) (hito 6).
