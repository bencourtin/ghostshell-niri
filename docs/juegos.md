# Menú de juegos (backlog de HANDOFF_V2)

El botón de mando de la bandeja abre el menú. Clic en un juego = lanzarlo
(`steam -applaunch`, activa el modo juego). Clic derecho = fijarlo primero
(`games.pinned`, War Thunder por defecto).

| Pieza | Archivo |
|---|---|
| Biblioteca de Steam | `services/Games.qml` |
| Modo juego | `services/GameMode.qml` |
| VRAM y Ollama | `services/Vram.qml` |
| Menú | `panels/GameMenu.qml` |
| Vistas en la isla | `island/GameView.qml`, `island/VramView.qml` |

**Modo juego:** apaga desenfoque y animaciones, silencia avisos (menos los
críticos) y descarga los modelos de Ollama. No modifica tus ajustes guardados.
**Se apaga solo** unos 10 s después de cerrar el juego (se detecta por el
proceso `reaper` de Steam). Si lo lanzas desde el menú y no llega a abrirse, se
apaga a los 5 minutos. Activado a mano y sin juego, se queda encendido. El
botón de mando queda resaltado mientras está activo. También: `> modo juego` en el lanzador y
`qs ipc -p ~/proyectos/niri-shell call game toggle`.

**VRAM:** `nvidia-smi pmon` por proceso; un proceso es «Juego» si su entorno
tiene `SteamAppId`. Solo se mide con el menú o la vista abiertos.
