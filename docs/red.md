# Red y puertos

Ajustes > Red y puertos, o `qs ipc -p ~/proyectos/niri-shell call settings open net`.

Los datos los lee `bin/net`, un programa en Rust sin dependencias. Se compila solo
al abrir la página por primera vez (`scripts/build-net.sh`, requiere `rustc`) y
corre únicamente con la página abierta, salvo que actives el aviso de abajo.

## Puertos
Sale de `ss -H -tulnp`. **local** es solo lo que escucha en loopback; el resto
cuenta como **LAN**. Los sockets UDP con puerto 32768 o mayor son casi siempre
clientes (Firefox, Discord): se listan como `udp temporal`, sin contar en la
cabecera ni avisar.

**Cerrar** pide dos clics (la petición caduca a los 4 s). Justo antes de actuar
se vuelve a comprobar que ese proceso sigue teniendo el puerto.

| Fila | Qué hace |
|---|---|
| Cerrar | SIGTERM a un proceso tuyo |
| Detener | `systemctl stop` (servicios) o `docker stop` (contenedores) |
| Requiere admin | de otro usuario: sin root no se ve ni se toca |
| del sistema | niri, Quickshell, PipeWire y demás piezas de la sesión |

Nunca se usa sudo. Docker solo se consulta si ya está en marcha.

## Aviso de puerto nuevo
Apagado por defecto (`net.portAlert`): encendido, revisa los puertos cada 5 s. Avisa en la isla una vez por
puerto expuesto; lo que ya escuchaba al arrancar no se anuncia. Respeta No
molestar: si no pudo mostrarse, lo intenta más tarde.

## Conexiones y dispositivos
No hay columna de velocidad: haría falta `nethogs` con privilegios. **Escanear**
hace un ping a cada dirección de tu /24, solo al pulsarlo y solo en redes privadas.

## Electrónica (apagada por defecto)
`electronics.enabled` en `config.json`, o el interruptor de Dispositivos.
Apagada no se vigilan puertos serie, y se ocultan la tarjeta de placa, el aviso,
el monitor, el perfil Electrónica y los ESP32 de la red. Los ESP32 se reconocen
por su nombre de host, así que uno sin nombre aparece como "dispositivo".

Piezas: `scripts/net.rs`, `services/NetInfo.qml`, `settings/PageNet.qml`,
`island/PortView.qml`.
