# Barra flotante

Una ventana layer-shell transparente por monitor (`bar/Bar.qml`), anclada al borde elegido, con cinco islas de vidrio:

```
[ventanas][apps]          [ isla central ]          [bandeja][sistema]
```

En Ajustes → Barra e islas se eligen el borde y el orden. La isla central
permanece centrada. Las anteriores se alinean al inicio del borde y las
posteriores al final. Con poco espacio, cada grupo admite desplazamiento.
Los campos `bar.edge` y `bar.order` se guardan en el JSON del proyecto.

## Islas

| Isla | Archivo | Datos | Interacción |
|---|---|---|---|
| Ventanas | `bar/WindowsIsland.qml` | `Niri` (event-stream) | clic = enfocar; tooltip = título |
| Apps | `bar/AppsIsland.qml` | — | abre la pestaña del panel lateral |
| Central | `island/CenterIsland.qml` | `Media` (MPRIS), reloj | clic para abrir el dashboard |
| Bandeja | `bar/TrayIsland.qml` | SystemTray, `Audio` | ver abajo |
| Sistema | `bar/SystemIsland.qml` | — | ajustes, centro de control y energía |

Los controles que todavía no hacen nada se ven atenuados y su tooltip dice en
qué hito llegan (regla del handoff: nada de controles falsos).

### Lanzador

El clic izquierdo en Apps abre el panel con categorías. El derecho abre el
lanzador en ese monitor. También puedes abrirlo o cerrarlo por IPC:

```sh
qs ipc -p ~/proyectos/niri-shell call launcher toggle
```

Escribe parte del nombre de una app o del título de una ventana. Usa ↑/↓ o Tab
para seleccionar e Intro para abrir o enfocar. Una expresión como `(2 + 3) * 4`
muestra el resultado y permite copiarlo con Intro. Escribe `>` para ver las
acciones disponibles.

Ambas vistas clasifican las entradas de escritorio con las mismas seis
categorías. Puedes corregir un ID en el objeto `appCategories` de
`~/.config/niri-shell/config.json`. Por ejemplo, `{"org.kicad.kicad": "Electrónica"}`.
Se aceptan IDs con extensión `.desktop` o sin ella.

### Ventanas
Un punto por ventana del escritorio visible de ese monitor, en el orden del
layout (`layout.pos_in_scrolling_layout`: columna, fila; las flotantes al
final). La activa del escritorio (`active_window_id`) es una píldora de 30 px
con el acento. `ScriptModel` con `objectProp: "id"` conserva el delegado de cada
ventana para que el ancho anime en vez de recrearse.

### Central
- Algo suena → carátula, título y ecualizador (360 px).
- En reposo aparecen las horas de Santiago y Shanghái según tzdata. La fecha corresponde a Santiago. En los laterales, las horas van apiladas y la carátula aparece si hay reproducción.

"Suena" = `MprisPlayer.isPlaying`. Si hay varios, gana el último que empezó.

### Bandeja
- **Clic izquierdo** en una app: la activa (`activate()`). Si la app solo
  tiene menú (`onlyMenu`), abre el menú.
- **Clic derecho**: menú completo de la app con el estilo del shell
  (`bar/TrayMenu.qml` y `TrayMenuEntries.qml`): casillas, iconos y submenús
  desplegables. Las entradas son las de la app, sin traducir; solo se quitan
  las marcas de atajo (`_`). Las que cierran la app van en "warm". Se cierra con
  un clic fuera o Esc.
- **Clic medio**: acción secundaria.
- Punto "warm": la app pide atención (`Status.NeedsAttention`).
- El mando de juegos permanece atenuado hasta implementar su menú.
- Volumen: el clic izquierdo abre el mezclador en la isla central, la rueda
  ajusta la salida un 5 % y el clic central alterna el silencio.

### Mezclador

Selecciona una salida en la fila superior. Cuando varias conexiones físicas
comparten nodo, PipeWire-Pulse proporciona sus nombres y el puerto activo.
La fila General ajusta la salida predeterminada. Cada fila de aplicación
controla todos sus flujos de reproducción; los de captura se excluyen.
Si los niveles de una app difieren, la fila muestra el más alto hasta que
ajustes el conjunto. El botón de cada fila alterna el silencio.

La isla conserva el mezclador abierto hasta pulsar ×, Esc o hacer clic fuera.
Los avisos pendientes se muestran al cerrarlo. Para abrirlo desde una terminal:

```sh
qs ipc -p ~/proyectos/niri-shell call panels toggle mixer
```


## Desenfoque sin tocar la config de niri

niri 26.04 implementa el protocolo `ext-background-effect-v1`, y Quickshell
0.3.2 lo expone como `BackgroundEffect.blurRegion`. La ventana le dice a niri
**qué zonas** desenfocar, y niri lo hace sin reglas en `config.kdl`:

```qml
BackgroundEffect.blurRegion: Region {
    Region { item: windows; radius: Theme.size.islandRadius }
    Region { item: center;  radius: Theme.size.islandRadius }
    ...
}
```

Cada isla se desenfoca con su forma de píldora, y los huecos entre islas
quedan transparentes. Con `Config.glass.blur = 0` las regiones se vacían y no
hay desenfoque.

**Limitación:** la intensidad no es por ventana. La fijan los valores globales
de niri (bloque `blur { passes …; offset … }`, por defecto 3 y 3), así que el
"22 px" de la config hoy solo funciona como encendido/apagado. Ajustarla de
verdad implica editar `~/.config/niri/config.kdl`; eso quedará para la pantalla
de Ajustes, mostrando el diff antes.

El modo por defecto de niri es "xray": detrás de la barra se ve el wallpaper
desenfocado, no las ventanas. Para una barra arriba del todo da lo mismo, y es
mucho más barato.

## Otros detalles de Wayland

- `exclusiveZone = 16 + 44`: niri reserva ese espacio en el borde elegido. La ventana mide
  más (sombra), pero lo extra no empuja a las ventanas.
- `mask`: solo las islas reciben clics; los huecos y la sombra dejan pasar el
  mouse.
- Namespace `niri-shell-bar` (visible en `niri msg layers`).

## Trampas encontradas

- **`grabFocus` en un popup necesita un clic real.** Abrir el menú de la bandeja
  por IPC falla ("Failed to create grabbing popup"): el compositor solo acepta la
  captura si la ventana acaba de recibir input. Con el mouse funciona.
- **Íconos monocromos blancos** (Steam manda `steam_tray_mono`): en modo claro
  no se ven. Los que tienen mono/symbolic/panel en el nombre se tiñen con
  `MultiEffect` (`brightness: -1` + `colorization: 1`) al color del texto.
- **`IconTheme` es un pragma** (solo se lee al arrancar): se eligió `Papirus`
  (simbólicos oscuros) porque el modo por defecto es claro.
- **`ClippingRectangle` no tiene `gradient`**: el degradado va en un
  `Rectangle` hijo.
- **Componentes en línea dentro de `bar/`**: igual que en el rice, mejor
  archivos propios en `components/` (MenuButton, Separator).
- **zsh**: no usar una variable llamada `path` en scripts de prueba: es el
  arreglo ligado a `PATH` y deja de encontrar comandos.

## Editor de la barra y entrada animada

**Ajustes > Barra e islas** (`settings/BarEditor.qml`): dos zonas, a cada lado
de la isla central. Cada isla se mueve con ◀ ▶ o arrastrando su nombre, y se
quita con ×; las quitadas reaparecen como «+ Nombre». La isla de sistema no se
puede quitar. Se guarda en `bar.order`: una isla ausente está quitada.

La isla central mide 400 px en reposo, con música o sin ella.

**Animaciones** (`services/Motion.qml`): los menús caen con rebote, el panel
lateral se desliza y los bloques de cada contenido entran uno tras otro (45 ms).
Ajustes > Avanzado > Animaciones las apaga.


## Distribución de teclado

En la isla de la bandeja, junto al volumen: `US` / `LATAM` (en barra vertical,
dos letras). Clic = siguiente, igual que Mod+Espacio. Los datos llegan por el
event-stream de niri (`KeyboardLayoutsChanged` y `KeyboardLayoutSwitched`).
Con una sola distribución no se muestra.
