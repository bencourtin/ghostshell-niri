# Lanzador (punto 16)

Super+D lo abre en el monitor con foco y Esc lo cierra. Por IPC:

```sh
qs ipc -p ~/proyectos/niri-shell call launcher toggle
qs ipc -p ~/proyectos/niri-shell call launcher search "w "   # abre ya en un modo
qs ipc -p ~/proyectos/niri-shell call launcher stats         # tiempos medidos
```

| Prefijo | Modo |
|---|---|
| (nada) | ventanas, apps por categoría, acciones, sesiones y archivos |
| `>` | acciones del shell: modo juego, perfiles, repetición, límite de la GPU |
| `w ` | ventanas: ir a una o cerrarla |
| `c ` | portapapeles: pegar, fijar, abrir un enlace, guardar una imagen |
| `=` | calculadora y unidades, con historial |
| `zh ` | diccionario local; frases con el modelo local del traductor |
| `:` | emojis |
| `p ` | procesos (CPU, RAM, GPU) |
| `s ` | ajustes rápidos |
| `@` | sesiones de trabajo y proyectos con git |
| `f ` | archivos |
| `?` | web y chat de IA; apagado hasta activarlo en Ajustes > Lanzador |

Los prefijos de letra necesitan un espacio detrás; Retroceso con el campo vacío
los quita. Sin prefijo, `2*(3+4)^2`, `12 km en mi` y `#5ee6d0` se reconocen solos.

Teclas: ↑↓ mueve, Tab cambia de sección, Ctrl+Tab de modo, Intro hace la primera
acción, Ctrl+Intro la segunda, Alt+1 a Alt+9 abre ese resultado.

## Reglas

- **Nada sale del equipo** salvo con `?`, y solo al pulsar Intro. Por eso la fila
  «Preguntar a la IA» ya no aparece en la búsqueda normal: vive en `?`.
- **Terminar un proceso siempre pide confirmación** y enseña el comando completo.
  Solo procesos tuyos; niri, el shell y lo que sostiene la sesión no lo ofrecen, y
  `launcher.py` lo vuelve a comprobar. Usa pidfd y la hora de inicio: si el PID
  cambió de dueño, no hace nada. SIGKILL es una acción aparte.
- El límite de la GPU pide confirmación y luego la contraseña (`pkexec`). Dura
  hasta reiniciar.
- No instala, desinstala ni borra nada.

## Cómo está hecho

```
LauncherWindow   la ventana: creada al arrancar, oculta hasta abrir
  LauncherCard   buscador, modos, lista, pie y teclado
    LauncherRow / LauncherPreview
services/Launcher.qml        modos, búsqueda, uso; todo lo inmediato
services/LauncherHelper.qml  -> scripts/launcher.py: archivos, diccionario,
                                proyectos y procesos; se cierra con el lanzador
services/Fuzzy.js, Calc.js   coincidencia y cálculo, sin eval
```

Para que cada tecla quepa en un cuadro: los nombres se preparan una vez, las filas
se reutilizan (la lista solo guarda huecos y cada fila lee `Launcher.rows[i]`) y la
vista previa tiene un número fijo de elementos que se rellenan u ocultan. Lo lento
espera 80 ms sin teclas y lleva un número de búsqueda (`gen`): una respuesta vieja
nunca pisa a una nueva.

El uso (veces y última vez) y el historial de cálculos se guardan al cerrar en
`~/.local/state/niri-shell/launcher.json`.

## Diccionario

No va en el repo por su licencia y tamaño (29 MB ya generado). Para crearlo:

1. HISPACEDIC (español, 4.400 palabras, GPL):
   <https://sourceforge.net/projects/hispacedic/files/> y descomprimir.
2. CC-CEDICT (inglés, 125.000 palabras, CC BY-SA 4.0):
   <https://www.mdbg.net/chinese/dictionary?page=cc-cedict>
3. `python3 scripts/launcher-data.py dict hispacedic.u8 cedict_1_0_ts_utf-8_mdbg.txt.gz`

Lo que solo está en inglés sale marcado con «en».

## Archivos: plocate o fd

Se usa plocate si tiene indexada la carpeta y, si no, `fd` (que lee el disco en cada
búsqueda). En btrfs, `updatedb` se salta `/home` cuando es un subvolumen y
`/etc/updatedb.conf` dice `PRUNE_BIND_MOUNTS = "yes"`; con `"no"` lo indexa.
Lo oculto, `node_modules`, `target` y similares no salen.

## Pruebas

```sh
node tests/launcher.test.js          # coincidencia, cálculo, unidades, colores
python3 tests/launcher_helper.py     # el ayudante, con procesos reales
```
