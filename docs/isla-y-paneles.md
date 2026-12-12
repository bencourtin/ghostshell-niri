# Notificaciones, isla dinámica, dashboard, media y clima (hito 4)

## Decisiones del usuario (preguntas abiertas del handoff)

- **Clima:** Santiago por defecto y Shanghái como segunda ciudad
  (`Config.weather`: `city/latitude/longitude` y `city2/latitude2/longitude2`).
- **Pestaña Dev:** git de los repos · GPU · contenedores Docker · puertos serie ·
  modelos de Ollama.
- **Notificaciones:** el servidor nuevo solo se probó en vivo deteniendo el shell
  del rice unos minutos; no se cambió nada permanente.

## Isla dinámica (`island/`, `services/IslandState.qml`)

| Estado | Tamaño | Cuándo | Clic |
|---|---|---|---|
| idle | 360×44 / 280×44 | reposo (música o reloj) | abre el dashboard (Media si suena algo) |
| dash | 560×400 | el usuario lo abre | — (fuera o Esc cierra) |
| notif | 380×110 | llega una notificación, 5 s | acción por defecto + descartar |
| vol | 300×44 | cambia el volumen, 1,5 s | — |
| media | 420×110 | cambia la canción, 4 s | dashboard → Media |
| serial | 360×120 | se conecta un /dev/ttyUSB* o ttyACM*, 4 s | dashboard → Dev |

Prioridad de los temporales: notif > vol > serial > media. Las notificaciones se
encolan; las críticas no se ocultan solas; con No molestar no se anuncian (salvo
críticas) pero quedan en Avisos.

El "morph": ancho, alto y radio animan con la curva con rebote del mockup y el
contenido entra con fundido. La ventana de la barra mide siempre lo necesario
para la isla más grande (transparente, la máscara deja pasar los clics), así no
se redimensiona en cada cuadro.

**No implementados** (sin fuente de datos real, en vez de simularlos): el estado
"pipeline" del mockup, y el estado "chat" (hito 6).

### Cerrar el dashboard con un clic fuera

El dashboard vive en la ventana de la barra (capa `top`). Para atrapar los clics
de fuera y el teclado se reutiliza la capa de paneles (`overlay`), con una
**máscara con un hueco** del tamaño de la isla expandida
(`Region` + `Intersection.Subtract`): los clics en el hueco atraviesan la capa y
llegan al dashboard; los de fuera lo cierran. Teclas: Esc, ←/→ (pestañas).

### Pestañas del dashboard

- **Resumen:** clima de casa, perfil (os, wm, tiempo encendido), reloj vertical,
  calendario del mes, barras cpu/ram/disco, reproduciendo con controles.
- **Media:** visualizador circular de 48 barras con **cava** (`cava/config`,
  salida raw ascii; solo corre con la pestaña abierta y algo sonando), carátula,
  controles, progreso (si el reproductor informa duración), traer ventana,
  cambiar de reproductor, cerrar reproductor, GIF opcional (`dashboard.gif`).
- **Rendimiento:** CPU (+ temperatura), RAM, GPU (nvidia-smi), disco `/`.
- **Dev:** ver arriba. Se consulta cada 5 s solo con la pestaña abierta.

`SysStats` mide solo mientras el dashboard está abierto (`watchers`).

## Panel lateral (`side/`)

Se abre desde la isla de apps; pestañas Avisos · Apps · Clima · (Chat IA, hito 6).

- **Avisos:** perfil (banner = wallpaper, avatar = `~/.face` o inicial),
  No molestar, Limpiar todo, grupos por app plegables. Clic en un aviso = su
  acción por defecto; clic derecho en un grupo = descartarlo.
- **Apps:** buscador (con foco al abrir; Enter abre la primera) y grilla de 4
  columnas; las más usadas primero (`~/.local/state/niri-shell/apps.json`).
- **Clima:** las dos ciudades con su hora local, tarjeta con lluvia animada si
  llueve, modos Clima/Aire/Viento con 6 días y curvas, y 6 horas con curva.
  Open-Meteo (pronóstico + calidad del aire `us_aqi`), cada 15 min, sin clave.

## IPC nuevos

```sh
qs ipc -p ~/proyectos/niri-shell call island dash          # abrir/cerrar dashboard
qs ipc -p ~/proyectos/niri-shell call island tab media     # sum|media|perf|dev
qs ipc -p ~/proyectos/niri-shell call panels toggle side:clima   # side:info|apps|clima
qs ipc -p ~/proyectos/niri-shell call notifs dnd|clear|toggle|count
```

## Trampas encontradas

- **El escáner de Quickshell lee imports solo hasta la primera llave**, igual que
  el `pragma Singleton`, aunque esté en un comentario. `Bar.qml` decía
  "bloque `blur {}`" en su cabecera y `import qs.island` nunca se registró
  ("module qs.island is not installed"). Regla del proyecto: **pragma e imports
  primero, comentarios después**.
- **`transient` es palabra reservada** en QML (no sirve como nombre de propiedad).
- **`escape` no sirve como nombre de función** ("Illegal method name").
- **`border` en un Rectangle es propiedad agrupada**: no se puede redeclarar como
  `property real border`.
- **Firefox no informa la duración** por MPRIS: sin `lengthSupported`/`length` la
  barra de progreso se oculta y se muestra "sin duración".
- **La posición de MPRIS no se actualiza sola**: un Timer llama a
  `positionChanged()` cada segundo mientras suena.
- **El `sort` de QML no es estable**: con empates el orden sale mezclado; siempre
  desempatar (las apps, por nombre).
- **RowLayout + `fillWidth` + `preferredWidth: 1`** no repartió columnas iguales
  aquí; para columnas alineadas con una curva, `Row` con
  `width = ancho / cantidad`.
- **Solo un servidor de notificaciones a la vez**: si otro tiene
  `org.freedesktop.Notifications`, Quickshell avisa y lo toma solo cuando se
  libera.
