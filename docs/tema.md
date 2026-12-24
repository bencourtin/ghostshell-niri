# Tema y configuración (hito 1)

## El recorrido de un color

```
config.json ──► Config.qml ──► Theme.qml ──► scripts/theme.sh ──► matugen
                                   ▲                                  │
                                   └──── FileView ◄── colors.json ◄───┘
```

1. **`config.json`** guarda las decisiones del usuario: origen (wallpaper o color
   manual), modo, esquema, contraste, opacidad y desenfoque del vidrio.
2. **`Config.qml`** lo lee con `FileView` + `JsonAdapter`. Cada propiedad
   declarada es una clave del JSON y su valor inicial es el valor por defecto.
   Cambiar una propiedad desde QML la escribe de vuelta al disco; editar el
   archivo a mano la recarga.
3. **`Theme.qml`** junta los valores que afectan al color en una cadena
   (`genKey`). Si cambia, espera 300 ms (para agrupar cambios seguidos) y corre
   `theme.sh` con un arreglo de argumentos (nunca `sh -c`).
4. **`theme.sh`** valida los argumentos y llama a matugen con su **propia**
   config (`-c matugen/config.toml`), así no toca la del rice. Siempre pasa
   `--source-color-index 0` para que matugen no se quede preguntando.
5. **matugen** rellena `matugen/templates/colors.json` y lo escribe en
   `~/.local/state/niri-shell/colors.json`.
6. El `FileView` de Theme vigila ese archivo; al cambiar, lo recarga y todo lo
   que use `Theme.accent`, `Theme.glass`, etc. se recolorea solo.

## Tokens del mockup → Theme

| Mockup | Theme | Rol de Material (matugen) |
|---|---|---|
| `--ac` | `accent` | `primary` |
| `--on` | `accentFg` | `on_primary` |
| `--tx` | `text` | `on_surface` |
| `--mut` | `muted` | `on_surface_variant` |
| `--ov` | `overlay` (al 10–15 %) | `on_surface` |
| `--surf` | `surface` | `surface` |
| `--surf2` | `surface2` | `surface_container` |
| `--warm` / `--onwarm` | `warm` / `warmFg` | `tertiary` / `on_tertiary` |
| `--glass` + `--op` | `glass` | `surface` con `glassOpacity` |
| `--blur` | `blur` | región de desenfoque del compositor |

Todos los roles están además en `Theme.colors.<nombre>` (p. ej.
`Theme.colors.secondaryContainer`). Los nombres de clave usan sufijo `Fg` en vez
de `on…` porque `JsonAdapter` no acepta propiedades que empiecen por `on`
(QML las toma por manejadores de señal), y `danger` en vez de `error`.

Ayudas: `Theme.alpha(color, a)` y `Theme.mix(a, b, p)` (como `color-mix` del mockup).

### Regla de la opacidad

En modo claro el vidrio nunca baja de 70 % aunque la config diga menos: con
menos opacidad, el texto oscuro pierde contraste sobre wallpapers oscuros.

## IPC

```sh
qs ipc -p ~/Projects/niri-shell call theme status
qs ipc -p ~/Projects/niri-shell call theme setMode light|dark
qs ipc -p ~/Projects/niri-shell call theme toggleMode
qs ipc -p ~/Projects/niri-shell call theme setScheme expressive
qs ipc -p ~/Projects/niri-shell call theme setContrast 0.5      # -1..1
qs ipc -p ~/Projects/niri-shell call theme setSource wallpaper|color
qs ipc -p ~/Projects/niri-shell call theme setColor '#5ee6d0'   # pasa a origen "color"
qs ipc -p ~/Projects/niri-shell call theme setOpacity 82        # 30..100
qs ipc -p ~/Projects/niri-shell call theme setBlur 22           # 0..40
qs ipc -p ~/Projects/niri-shell call theme regenerate           # p. ej. tras cambiar el wallpaper
```

Cada función valida su argumento y devuelve `ok` o el motivo del rechazo.

## Trampas encontradas

- **`pragma Singleton` va antes de cualquier `{`**, incluso en comentarios:
  Quickshell lo busca leyendo hasta la primera llave.
- **`watchChanges` no vigila un archivo que no existía** cuando `FileView`
  empezó a mirarlo. En la primera ejecución, tras crear `config.json`, Config
  apaga y enciende la vigilancia. Las escrituras atómicas (renombrar sobre el
  archivo) en cambio sí se siguen bien.
- **matugen resuelve `input_path` relativo a su archivo de config**, no al
  directorio actual. Por eso la plantilla se referencia como `./templates/...`.
- **zsh no separa variables en palabras**: `I="qs ipc ..."; $I status` falla.
  Usar una función.

## Pendiente (fuera del hito 1)

- Regenerar solo al cambiar el wallpaper: hoy se regenera al arrancar y por IPC.
  Conectarlo implica tocar el script de wallpaper del rice.
- Plantillas para otros destinos (bordes de niri, terminal, GTK, Qt, Firefox):
  la pantalla Tema del mockup los muestra como interruptores; llegan con Ajustes.

## Prueba del vidrio en niri

Ejecuta `qs -p ~/Projects/niri-shell/preview.qml`. En la ventana puedes cambiar
el modo y el esquema. La vista usa la configuración del proyecto y el mismo
componente Glass de la barra. Para comparar sobre un fondo con detalle,
ejecuta en otra terminal:

```sh
qs ipc -p ~/Projects/niri-shell/preview.qml call theme status
qs ipc -p ~/Projects/niri-shell/preview.qml call theme setBlur 0
qs ipc -p ~/Projects/niri-shell/preview.qml call theme setBlur 22
```

Cero retira la región de desenfoque. Un valor positivo la activa y niri decide
la intensidad global. Si tenías otro valor, restáuralo al terminar.

## Obsidian

`matugen/templates/obsidian.css` genera
`<bóveda>/.obsidian/snippets/matugen-shell.css` (una entrada por bóveda en
`matugen/apps/obsidian.toml`; hoy `~/Notas/obsidian-git-notes`). Trae claro y oscuro:
la app elige según su propio modo. Se activa una sola vez en Obsidian, en
Ajustes → Apariencia → Fragmentos CSS → `matugen-shell`; los cambios de color
se aplican sin reiniciar. El archivo está en el `.gitignore` de la bóveda.

El interruptor **Obsidian** de Ajustes → Tema → "Aplicar tema a" decide si se
genera. Apagarlo no borra el fragmento: se queda con los últimos colores hasta
que lo desactives en Obsidian. El de **Spotify** funciona igual (apagado por defecto).

## Spotify (Spicetify, tema NiriGlass)

Preparación, una sola vez (parchea los archivos del cliente):

```sh
mkdir -p ~/.config/spicetify/Themes/NiriGlass
cp spicetify/user.css ~/.config/spicetify/Themes/NiriGlass/
scripts/theme.sh --apps spotify          # genera color.ini
spicetify config current_theme NiriGlass color_scheme matugen
spicetify backup apply
```

Después, el interruptor **Spotify** regenera `color.ini` y corre
`spicetify -n refresh`; un cliente abierto toma los colores al reiniciarlo.

- Volver al cliente original: `spicetify restore`.
- Tras una actualización de Spotify: `spicetify restore backup apply`.
- El matugen del rice sigue escribiendo colores para `Hazy`, que ya no se usan.

## Nautilus

El interruptor **Nautilus** de Ajustes → Tema → "Aplicar tema a" genera
`~/.config/gtk-4.0/matugen-nautilus.css` y añade su `@import` a `gtk.css`. La
primera vez muestra el diff y no escribe nada hasta que pulses **Aplicar**.
Apagarlo quita esa línea y borra el archivo generado. Antes de cada escritura
se guarda una copia en `~/.config/niri-shell/backup/`.

Todo va limitado a `window.nautilus-window`, así que no afecta a otras apps.
GTK no recarga el CSS en caliente: cierra Nautilus con `nautilus -q`.

El desenfoque necesita una regla en la config de niri (no la escribe el shell):

```kdl
window-rule {
    match app-id="^org\\.gnome\\.Nautilus$"
    draw-border-with-background false
    background-effect {
        blur true
    }
}
```

## Zed

El interruptor **Zed** de Ajustes → Tema → "Aplicar tema a" genera
`~/.config/zed/themes/matugen.json` con cuatro temas: Matugen Dark y Matugen Light
(vidrio) y sus versiones Solid, sin transparencia. Elige uno en Zed una sola vez con
Ctrl+K Ctrl+T; después cambia solo con el fondo, también con Zed abierto. Apagar el
interruptor borra ese archivo.

Matugen escribe la paleta (`matugen/templates/zed.json`) y `scripts/zed.py` arma el
tema. Los colores del código son los de la maqueta y no dependen del fondo; el acento
sí. Si el acento se parece a uno de ellos, ese pasa a usar el color terciario.

El shell no toca `~/.config/zed/settings.json`. Para que siga el modo claro u oscuro
y para que el vidrio se vea bien en niri:

```json
"theme": { "mode": "system", "light": "Matugen Light", "dark": "Matugen Dark" },
"window_decorations": "server"
```

Con `"server"` niri dibuja el borde alrededor. Sin eso lo pinta también detrás de la
ventana y se transparenta. El desenfoque lo pide Zed: no hace falta una regla en niri.
Probado con Zed 1.33.
