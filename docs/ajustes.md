# Ajustes (hito 5)

Se abre con **clic izquierdo en el engranaje**, desde "Todos los ajustes" del
centro de control, o por IPC:

```sh
qs ipc -p ~/proyectos/niri-shell call panels toggle settings
qs ipc -p ~/proyectos/niri-shell call settings open theme   # home|general|wall|theme|store|bar|ai|screen|adv
```

Es un diálogo centrado de 960×744 en la capa de paneles (como el resto de
paneles: Esc o clic fuera lo cierran). Es opaco, no de vidrio, como en el mockup.
Todo se guarda en `~/.config/niri-shell/config.json` al instante.

## Qué hace cada sección

| Sección | Funciona | Atenuado (y por qué) |
|---|---|---|
| **Cuenta** | banner (fondo actual), avatar, usuario@equipo, sistema, red; Bluetooth (adaptador y dispositivos emparejados); mapa de atajos de niri; modo de color; atajos a Tema y Fondo; 6 fondos | idioma (solo español), configurar atajos (están en la config de niri), nube (no hay rclone) |
| **General** | formato 24/12 h, unidades (°C/km/h ↔ °F/mph en Open-Meteo), ciudad principal (intercambia con la segunda), duración de avisos (5 s, 10 s, hasta cerrar) | idioma, iniciar con niri (editar `config.kdl`) |
| **Fondo** | todos los fondos de `wallpaper.dir` (clic = aplicar con el script del rice y regenerar el tema), cambio automático cada hora o día | carpeta (en config.json), transición (la fija el script), un fondo por monitor (hay uno) |
| **Tema** | origen (fondo o color manual + 6 semillas), modo, esquema, contraste, paleta real, comando de matugen | aplicar a niri/terminal/GTK/Qt/Firefox (escribiría en configs de otras apps) |
| **Almacenamiento** | disco por categorías con barra, detalle plegable, lista de entornos virtuales, **modelos de IA con tamaño y borrado con confirmación**, volver a medir | — |
| **Barra e islas** | opacidad, desenfoque (0 = apagado), isla central (con música / solo hora), fecha 中文/español, temperatura, bandeja | posición, auto-ocultar (no implementados) |
| **Chat IA** | — | todo: llega en el hito 6 |
| **Pantalla y audio** | salida y entrada de audio (siguiente dispositivo), escala por monitor (en caliente), luz nocturna manual/al atardecer, bloquear y suspender por inactividad | — |
| **Avanzado** | recargar, exportar config (copia a `~/niri-shell-config-AAAAMMDD.json`), ver registros (`qs log` en Alacritty), animaciones sí/reducidas/no | importar (sin selector de archivos), FPS |

## Detalles de implementación

- **Inactividad** (`services/Idle.qml`): `IdleMonitor` (protocolo
  ext-idle-notify) con `respectInhibitors: true`, así la Cafeína del centro de
  control (que es un inhibidor) lo pausa. Bloquear = `qs -c lock -n`;
  suspender = bloquear + `systemctl suspend`. Por defecto **nunca**: hay que
  activarlo en Ajustes.
- **Escala** (`services/Display.qml`): `niri msg output <nombre> scale <x>`
  cambia en caliente sin tocar `config.kdl`; dura hasta reiniciar niri.
- **Luz nocturna al atardecer**: `wlsunset -l <lat> -L <lon>` con la ciudad de
  casa, siempre corriendo; el acceso del centro de control muestra "al atardecer".
- **Animaciones**: `Theme.anim.scale` = 1 / 0,5 / 0; todas las duraciones del
  shell salen de ahí.

## Almacenamiento

`services/Storage.qml` mide con `df` el disco y con `du -sb` cada carpeta,
una tras otra, solo al abrir la sección. "Entornos virtuales" lista cada
carpeta con `pyvenv.cfg` del home (solo lectura) y su tamaño se resta de
"Proyectos"; es el tamaño aparente, sin descontar datos compartidos en btrfs. "Otros" = usado − lo clasificado
(incluye instantáneas de btrfs y lo que no cae en ninguna categoría).

### Modelos de Hugging Face: los pesos no están donde parece

En este equipo cada `models--autor--nombre` solo tiene enlaces simbólicos hacia
un almacén compartido (`hub/blobs/xx/<hash>`, 8 GB). Consecuencias:

- **Medir**: `du -sb` daba 3–11 MB por modelo. Hay que seguir enlaces:
  `du -sbL` (8,5 GB en total).
- **Borrar**: `rm -rf` de la carpeta no liberaría nada. `scripts/hf-rm.sh`
  borra la carpeta **y** los archivos del almacén que solo usa ese modelo;
  los que comparte con otro se quedan. Valida que la ruta sea una carpeta
  `models--*` directamente dentro del hub.

El script se probó en un hub falso. La primera versión tenía un `find` anidado
que fallaba en silencio y **borraba también el archivo compartido**; ahora usa
un bucle simple y se detiene si algo falla (`set -euo pipefail`).

## Trampas encontradas

- **La recarga en caliente atrapa estados intermedios**: si un archivo queda
  roto un instante, Quickshell sigue con la versión anterior y el log muestra el
  error viejo. Ante la duda, reiniciar `qs`.
- **La recarga reinicia los singletons**: un IPC lanzado justo durante la
  recarga se pierde (la sección de Ajustes volvía a "Cuenta").
- **Ruta del fondo**: el tema usa el enlace `current_wallpaper`, pero una
  `Image` con la misma ruta no se recarga al cambiar el destino del enlace. El
  banner usa la ruta resuelta (`readlink -f`).

## Entornos y procesos (backlog 9)

`settings/PageEnv.qml`. Los entornos son `dashboard.services` de `config.json`
(detener pide un segundo clic; Docker se despliega con sus contenedores). La
tabla de procesos (`services/Processes.qml`) lista los 8 tuyos que más usan CPU
o RAM. «Terminar» envía `TERM` tras confirmar; niri, Quickshell y los servicios
de la sesión salen como «del sistema». Los perfiles de arriba aún no existen.

## Perfiles (backlog 10)

`services/Profiles.qml`. En Ajustes > Entornos y procesos, o `> perfil ...` en
el lanzador.

| Perfil | Qué hace |
|---|---|
| Normal | detiene Docker y desactiva el modo juego |
| Programar | inicia Docker |
| Electrónica | desactiva el modo juego y abre el monitor serie de la placa |
| Jugar | detiene Docker, activa el modo juego y usa los audífonos |

Con contenedores en marcha, Normal y Jugar piden repetir. Docker se detiene
junto con `docker.socket`. `wt-netwatch` no se toca.

El monitor es `scripts/serial-monitor.py` (`dashboard.serialBaud`, 115200).
Para abrir `/dev/ttyUSB*` el usuario debe estar en el grupo `uucp`.

## Secciones del esquema (2026-12-15)

Ventanas y niri, Notificaciones, Atajos, Entrada, Energía y juegos, Inicio y
servicios y Privacidad salen de `services/SettingsSchema.js`. Una fila se ve
atenuada, con el motivo, si no está implementada.

- **↺** devuelve la fila a su valor por defecto; **Restablecer sección**, todas.
  En las filas de niri el valor por defecto es el de **tu** `config.kdl`.
- El buscador mira nombre, pista, grupo y sección.

### Lo que va a niri
Se guarda primero en `config.json` (`niriPrefs`). Nada llega a niri hasta
**Ver diff** y **Aplicar**. `scripts/niri-settings.py` entonces:

1. valida una copia con `niri validate`;
2. guarda copia en `~/.config/niri-shell/backup/niri-FECHA/`;
3. escribe `~/.config/niri/shell-generated.kdl` (el anterior queda en `.prev`);
4. añade una vez `include optional=true "shell-generated.kdl"` al final de
   `config.kdl` (sigue el enlace a tu repo).

**Restaurar anterior** intercambia con `.prev`. Para dejar de usarlo, borra la
línea del include.

Límites de niri: un include no puede quitar un atajo (la tecla vieja queda
anulada con `spawn "true"`) ni apagar `focus-follows-mouse` o
`warp-mouse-to-focus` si tu config los enciende.

Iconos: `components/LineIcon.qml`. El esquema y los iconos se generaron desde la
tabla `RICH` de `mockup.dc.html`; a partir de ahora se editan a mano.
