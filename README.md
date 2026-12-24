# niri-shell

Shell de escritorio personal hecho con Quickshell sobre niri.
El diseño vigente está en `HANDOFF.md` y las maquetas `*.dc.html`;
`HANDOFF_V2.md` es anterior y queda como historia.

Es un proyecto personal, pensado para CachyOS/Arch con una GPU NVIDIA. Algunas
funciones dependen de scripts de mi configuración de niri que no están en este
repositorio (ver [Dependencias](#dependencias)).

Probado con **Quickshell 0.3.2**, **niri 26.04** y **matugen 4.2.0**.

![Demostración: avisos, dashboard, centro de control y modo oscuro](docs/showcase/demo.gif)

## Novedades

### Lanzador

Super+D. Un solo buscador para apps, ventanas, cálculos, conversiones, emojis,
diccionario chino, portapapeles, sesiones de trabajo y acciones del shell. Nada sale
del equipo, salvo el modo web, apagado de fábrica. Más en [docs/lanzador.md](docs/lanzador.md).

![Lanzador: apps, conversión, cálculo, emojis, diccionario, portapapeles, sesiones y acciones](docs/showcase/lanzador.gif)

### Tema de Zed

El editor toma los colores del fondo de pantalla y cambia en vivo, en oscuro y en
claro, con o sin transparencia. Se enciende en Ajustes > Tema. Más en
[docs/tema.md](docs/tema.md#zed).

![Zed cambia de colores al cambiar el fondo y al pasar a modo claro](docs/showcase/zed.gif)

### Clima

Resumen con consejos, siete días y 24 horas, calidad del aire, viento, sol y luna,
con el cielo animado. Datos de [Open-Meteo](https://open-meteo.com), sin clave. Más
en [docs/clima.md](docs/clima.md).

<p align="center">
  <img src="docs/showcase/clima.gif" width="392" alt="Panel de clima: Hoy, Semana, Aire y viento, Sol y luna">
</p>

## Capturas

| Notificaciones | Dashboard (oscuro) |
|---|---|
| ![Tarjetas de aviso](docs/showcase/notificaciones.jpg) | ![Dashboard](docs/showcase/dashboard-oscuro.jpg) |
| **Rendimiento** | **Centro de control** |
| ![Rendimiento](docs/showcase/rendimiento.jpg) | ![Centro de control](docs/showcase/centro-de-control.jpg) |
| **Ajustes de tema** | **Menú de apagado** |
| ![Ajustes](docs/showcase/ajustes-tema.jpg) | ![Menú de apagado](docs/showcase/apagado.jpg) |

Capturas y vídeos tomados en un niri anidado, con datos de ejemplo.

## Ejecutar

Los ejemplos suponen el repositorio clonado en `~/Projects/niri-shell`. Los
ajustes traen esa ruta en la lista de repos del dashboard.

```sh
qs -p ~/Projects/niri-shell                       # el shell
qs -p ~/Projects/niri-shell/preview.qml           # solo el tema, sin servicios de sesión
qs ipc -p ~/Projects/niri-shell call dev preview  # abrir/cerrar la vista
```

No hace falta enlazarlo a `~/.config/quickshell`: corre desde esta carpeta y
la vista de tema puede ejecutarse junto al shell de la sesión.

## Estructura

```
shell.qml              entrada: una barra por monitor (+ vista de desarrollo)
bar/                   la barra y sus islas laterales
island/                isla dinámica central y dashboard (Resumen, Media, Rendimiento, Dev)
side/                  panel lateral (Avisos, Apps, Clima, Chat IA)
settings/              ventana de Ajustes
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
services/Interruptions.qml qué se cortaría al reiniciar o apagar
services/WallPickerState.qml  selector de fondos y Wallhaven
services/FileTray.qml  bandeja de archivos
services/Binds.qml     atajos de niri para la chuleta (con scripts/niri-binds.py)
services/Clipboard.qml historial del portapapeles (con scripts/clipboard.py)
services/Capture.qml   capturas, OCR y grabación (con scripts/capture.py)
services/Privacy.qml   micrófono, cámara y pantalla en uso (con scripts/privacy.py)
services/Updates.qml   actualizaciones pendientes (checkupdates y paru)
services/Profiles.qml  perfiles (normal, programar, electrónica, jugar)
services/ClaudeCode.qml  Claude Code: estado y permisos (con scripts/claude-hook.py)
services/Games.qml     juegos de Steam
services/GameMode.qml  modo juego (+ IPC "game")
services/Vram.qml      VRAM y modelos de Ollama
services/Toggles.qml   cafeína y luz nocturna (wlsunset)
services/Panels.qml    qué panel está abierto (+ IPC "panels")
services/IslandState.qml estado de la isla dinámica (+ IPC "island")
services/Notifs.qml    servidor de notificaciones (+ IPC "notifs")
services/Toasts.qml    tarjetas de aviso y su nivel (docs/notificaciones.md)
services/Weather.qml   clima de dos ciudades (Open-Meteo), con caché
services/WeatherCalc.js  luna, resumen, consejos y unidades, sin red
services/SysStats.qml  CPU, RAM, disco, GPU, tiempo encendido
services/DevInfo.qml   git, Docker, puertos serie, Ollama
services/Cava.qml      niveles de audio para el visualizador
services/Apps.qml      apps instaladas y su uso
services/Launcher.qml  lanzador: modos, búsqueda y acciones (+ IPC "launcher", docs/lanzador.md)
services/LauncherHelper.qml  lo lento del lanzador (con scripts/launcher.py)
services/Sessions.qml  sesiones de trabajo del lanzador
services/Session.qml   usuario, equipo, avatar, versión de niri
services/Idle.qml      bloqueo y suspensión por inactividad
services/Storage.qml   uso del disco y modelos de IA
services/Display.qml   escala de los monitores (niri msg output)
services/Wallpapers.qml fondos de la carpeta y cómo aplicarlos
scripts/hf-rm.sh       borra un modelo de Hugging Face y sus pesos exclusivos
scripts/serial-monitor.py monitor serie (sin dependencias)
scripts/niri-binds.py  lee los binds de la config de niri (solo lectura)
scripts/clipboard.py   almacén del historial del portapapeles
scripts/nostdin.sh     ejecuta un comando con stdin cerrado (para codex exec)
services/Chat.qml      chat con Claude (claude -p) y ChatGPT (codex exec) (+ IPC "chat")
cava/config            config de cava (salida raw para el visualizador)
scripts/zed.py         arma el tema de Zed con la paleta de matugen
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
| `~/.local/state/niri-shell/weather-cache.json` | última respuesta del clima |
| `~/.config/zed/themes/matugen.json` | tema de Zed, si está encendido (no editar) |

## Dependencias

Obligatorias: `quickshell`, `niri`, `matugen`, `python`.

Para Ajustes > Red y puertos: `rust` (compila `scripts/net.rs` la primera vez).

Fuentes: Space Grotesk (Google Fonts, licencia OFL), JetBrainsMono Nerd Font y
Noto Sans CJK (`noto-fonts-cjk`).

Opcionales, según la función:

| Función | Programas |
|---|---|
| Red y Bluetooth | `nmcli`, `bluetoothctl` |
| Audio y energía | `pipewire`, `pactl`, `powerprofilesctl` |
| Brillo y luz nocturna | `ddcutil`, `wlsunset` |
| Captura, OCR, grabación y portapapeles | `grim`, `satty`, `tesseract`, `gpu-screen-recorder`, `wl-clipboard` |
| Lanzador | `wtype` (pegar), `fd` o `plocate` (archivos), `wl-clipboard`; diccionario: [docs/lanzador.md](docs/lanzador.md) |
| Visualizador | `cava` |
| Dashboard | `nvidia-smi`, `docker`, `git`, `ollama` |
| Actualizaciones | `checkupdates`, `paru` |
| Chat y Claude Code | `claude`, `codex` |
| Terminal | `alacritty` |

Fuera de este repositorio:

- El script de fondos: `~/.config/niri/scripts/wallpaper.sh` (se cambia con
  `wallpaper.setCommand` en `config.json`). El fondo actual se lee de
  `~/.config/niri/current_wallpaper`.
- La pantalla de bloqueo: `qs -c lock`, una configuración de Quickshell aparte.

## Hitos de v1 (`HANDOFF_V2.md`)

1. ✅ Tema y config
2. ✅ Barra (posición y orden configurables)
3. ✅ Isla central (música o fecha en mandarín, Santiago y Shanghái)
4. ✅ Lanzador y categorías
5. ✅ Notificaciones
6. ✅ Volumen (mezclador por app)
7. ✅ Menú de apagado

Backlog hecho: centro de control, menú de juegos ([docs/juegos.md](docs/juegos.md)) y
Claude Code en la isla ([docs/claude-code.md](docs/claude-code.md); requiere hooks).

Los hitos anteriores (tags `m1`–`m6`, de `HANDOFF.md`) cubren además centro de
control, dashboard, clima, Ajustes y chat IA. Notas de diseño:
 [docs/tema.md](docs/tema.md) (hito 1), [docs/barra.md](docs/barra.md) (hito 2),
[docs/centro-de-control.md](docs/centro-de-control.md) (hito 3),
[docs/isla-y-paneles.md](docs/isla-y-paneles.md) (hito 4),
[docs/ajustes.md](docs/ajustes.md) (hito 5),
[docs/chat-ia.md](docs/chat-ia.md) (hito 6),
[docs/estudio.md](docs/estudio.md) (estudio, enfoque, proyecto e historial).

## Licencia

MIT, ver [LICENSE](LICENSE).
