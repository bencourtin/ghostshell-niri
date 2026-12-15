# Aviso de placa conectada (backlog 14)

Al enchufar una placa serie (`/dev/ttyUSB*`, `/dev/ttyACM*`) la isla muestra la
ruta, el modelo que informa udev y la velocidad (`dashboard.serialBaud`, 115200).
Se va a los 8 s, salvo que tengas el puntero encima. También se abre desde la
tarjeta de la placa en el dashboard (pestaña Dev).

- **Monitor serial:** las últimas 4 líneas dentro de la isla, solo lectura. Se
  cierra al cerrar la vista y libera el puerto. No abre un puerto que otro
  programa ya tiene (un flasheo o el monitor de la terminal).
- **Copiar ruta:** deja `/dev/ttyUSB0` en el portapapeles.

Ojo: abrir el puerto reinicia muchas placas ESP32, y si empiezas a flashear con
el monitor abierto, ciérralo antes. Para leer el puerto tu usuario debe estar en
el grupo `uucp`: `sudo usermod -aG uucp $USER` y volver a iniciar sesión.

Piezas: `island/BoardView.qml`, `scripts/serial-monitor.py`, `services/DevInfo.qml`.

Desde el 2026-12-15 todo esto requiere activar Electrónica (docs/red.md).
