# Greeter (pantalla de inicio de sesión)

Reemplazo de ReGreet hecho con Quickshell. Referencia: sección "Greeter" del
handoff y `greeter.dc.html`.

**Estado:** instalador listo; falta ejecutarlo y probar con un reinicio.

```sh
qs -p ~/proyectos/niri-shell/greeter                          # pantalla completa
NIRI_GREETER_WINDOWED=1 qs -p ~/proyectos/niri-shell/greeter  # en ventana
```

Sin `GREETD_SOCK` la autenticación es falsa (`mal` falla, `codigo` pide un
segundo dato, el resto entra) y los botones de energía no ejecutan nada. El
botón de teclado sí cambia la distribución de la sesión actual. `Esc` sale.

## Archivos

| Archivo | Qué hace |
|---|---|
| `shell.qml` | ventana de vista previa o capas a pantalla completa |
| `Greeter.qml` | estado, greetd (o falso), energía, último usuario, teclado |
| `Scene.qml` | fondo, islas, reloj y ciudades |
| `LoginCard.qml` / `StartingCard.qml` | tarjeta de acceso y de arranque |
| `Glass.qml`, `Btn.qml`, `Icon.qml`, `Theme.qml` | piezas y colores |
| `info.py` | usuarios, sesiones y LED de Bloq Mayús |

Es autónomo a propósito: el usuario `greeter` no puede leer tu home, así que no
importa nada del shell.

## Datos compartidos

En modo real lee `/var/lib/niri-greeter-shared/` (`colors.json`, `wallpaper`,
`weather.json`) y guarda usuario y sesión en `/var/lib/niri-greeter/state.json`.
La contraseña nunca se guarda ni se registra.

`weather.json`: `{"home":{"temp":17},"other":{"temp":6}}`. Si falta, se omiten
las temperaturas.

## Instalación

```sh
sudo greeter/install.sh             # copia archivos; greetd sigue con ReGreet
sudo greeter/install.sh --activate  # además cambia /etc/greetd/config.toml
```

El instalador copia la app: tras modificar `greeter/`, hay que volver a ejecutarlo.
El shell (`services/GreeterExport.qml`) mantiene al día fondo, colores y clima.

## Vuelta atrás

Si niri o el greeter no arrancan, se abre ReGreet solo. Con el greeter abierto,
`Ctrl+Alt+R` también lo cambia por ReGreet. Si la pantalla queda colgada:
`Ctrl+Alt+F3`, iniciar sesión y

```sh
sudo cp /etc/greetd/config.toml.antes-niri-greeter /etc/greetd/config.toml
sudo systemctl restart greetd
```
