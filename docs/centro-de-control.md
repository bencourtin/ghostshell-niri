# Centro de control y menú de apagado (hito 3)

## Cómo se abren

| Panel | Desde la barra | IPC |
|---|---|---|
| Centro de control | clic derecho en el engranaje | `qs ipc -p ~/proyectos/niri-shell call panels toggle control` |
| Menú de apagado | botón de apagado, o el ícono ⏻ del centro de control | `... call panels toggle power` |
| Cerrar | clic fuera, Esc o el mismo botón | `... call panels close` |

Solo hay un panel abierto a la vez (`services/Panels.qml`). Pasar del centro
de control al menú de apagado redimensiona la misma tarjeta con animación.

## Por qué una capa de pantalla completa (y no un popup)

El primer intento natural es un `PopupWindow` con `grabFocus` (se cierra solo
al hacer clic fuera). Pero un popup con captura solo se puede abrir justo
después de un clic real: desde un atajo de teclado o por IPC el compositor lo
rechaza (lo vimos en el hito 2 con el menú de la bandeja).

`panels/PanelLayer.qml` es una ventana layer-shell **transparente**, en la capa
`overlay`, que cubre la pantalla debajo de la barra:

- un `MouseArea` de fondo cierra al hacer clic fuera de la tarjeta;
- `keyboardFocus: Exclusive` + `Keys.onEscapePressed` cierra con Esc;
- la ventana solo existe mientras hay un panel abierto o animando el cierre,
  así que no se queda con el teclado el resto del tiempo;
- `exclusionMode: Normal`: empieza donde termina la zona reservada de la barra,
  así la tarjeta queda 8 px debajo de la barra (como el mockup) aunque haya
  otra barra encima, y los clics sobre la barra siguen llegando a la barra.

La tarjeta pide desenfoque con `BackgroundEffect.blurRegion`, igual que las islas.

## Centro de control

**Sliders** (arrastrar, clic o rueda ±5):

| Slider | Servicio | Cómo |
|---|---|---|
| Brillo | `Brightness` | `ddcutil` por DDC/CI (VCP 0x10) al bus I2C del monitor |
| Volumen | `Audio` | PipeWire, salida por defecto |
| Micrófono | `Audio` | PipeWire, entrada por defecto |

`ddcutil` tarda ~0,3 s por escritura (con `--noverify`) y ~0,7 s por lectura.
`Brightness.set()` no lanza un proceso por cada movimiento: guarda el último
valor pedido y lo envía cuando termina la escritura anterior. El slider muestra
su valor local mientras se arrastra, así no salta.

**Accesos rápidos** (grilla de 6 columnas, anchos del mockup):

| Acceso | Qué hace | Nota |
|---|---|---|
| Red (3) | solo muestra estado | apagar la red desde aquí te dejaría sin conexión |
| Bluetooth (2) | enciende/apaga el adaptador | atenuado si no hay adaptador o el servicio está apagado |
| Cafeína (1) | inhibe la inactividad (`IdleInhibitor`, protocolo idle-inhibit) | el bloqueo y la suspensión por inactividad del shell la respetan |
| Micrófono (1) | silenciar micrófono | |
| Sonido (2) | silenciar salida | |
| Apariencia (3) | claro ↔ oscuro (regenera con matugen) | |
| No molestar (1) | silencia avisos no críticos | con el modo juego activo está forzado |
| Luz nocturna (5) | `wlsunset -t 4000 -T 4001` | con día y noche casi iguales, el tono no depende de la hora |

Cabecera: editar accesos sin implementar; ajustes; recargar shell
(`Quickshell.reload`); apagado abre el menú de apagado.

IPC de los interruptores (para atajos):
```sh
qs ipc -p ~/proyectos/niri-shell call toggles caffeine
qs ipc -p ~/proyectos/niri-shell call toggles nightLight
```

## Menú de apagado (punto 7 de v1)

Dos vistas, como el mockup: una cuadrícula 3 + 2 y una confirmación.

| Acción | Comando | Confirmación |
|---|---|---|
| Bloquear | `qs -c lock -n` (el bloqueo del rice) | no |
| Suspender | bloquear y `sleep 1 && systemctl suspend` | no |
| Cerrar sesión | `niri msg action quit --skip-confirmation` | sí |
| Reiniciar | `systemctl reboot` | sí |
| Apagar | `systemctl poweroff` | sí |

La confirmación lista lo que se interrumpiría (`services/Interruptions.qml`):
flasheos y paquetes (en negrita), compilaciones, Claude Code y Codex,
contenedores Docker (no al cerrar sesión), el chat del shell, la música y las
ventanas abiertas. Se consulta solo al abrirla. No detecta cambios sin guardar
y solo conoce los programas de su lista.

El botón que ejecuta queda deshabilitado hasta que termina la revisión y pasan
600 ms: así un doble clic en la lista no llega a confirmar. No hay atajo de
Intro. Esc o un clic fuera cancelan.

«Apagar al terminar la descarga» está en el mockup y no está implementado: se
muestra deshabilitado.

## Trampas encontradas

- **Un `Timer` dentro de un panel no sobrevive** a que el panel se cierre:
  la suspensión retrasada usa un comando fijo (`sh -c "sleep 1 && ..."`).
- **Panel con coordenadas absolutas + otra barra encima** = panel encimado a la
  barra. Con `exclusionMode: Normal` la posición sale de la zona reservada.
- **Sin el servicio `bluetooth`**, Quickshell avisa al arrancar
  ("Failed to create DBusObjectManagerInterface for org.bluez"). Es inofensivo:
  el acceso de Bluetooth queda atenuado.
