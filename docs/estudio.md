# Estudio y enfoque (punto 11 del handoff)

Cinco piezas independientes, cada una con su interruptor en Ajustes >
Estudio y enfoque (el historial, en Notificaciones).

| Pieza | Código | Datos en `~/.local/share/niri-shell/` (700) |
|---|---|---|
| Tarjetas HSK | `services/Hsk.qml`, `Srs.js`, `island/Hsk*.qml` | `hsk-deck.json` (tu mazo), `hsk-progress.json` |
| Traductor | `services/Translator.qml`, `panels/TranslateLayer.qml`, `scripts/translate.py` | — |
| Enfoque | `services/Focus.qml`, `island/Focus*.qml` | `focus.json` |
| Proyecto | `services/Project.qml`, `scripts/project.py`, `island/Project*.qml` | — |
| Historial | `services/History.qml`, `panels/HistoryPanel.qml` | `notifications.json` |

## Uso

- Isla en reposo: enfoque > música > tarjeta HSK > proyecto > reloj. Clic
  despliega; clic derecho abre siempre el dashboard.
- Enfoque: centro de control, `> enfoque` en el lanzador, Ajustes o
  `qs ipc -p ~/proyectos/niri-shell call focus start|pause|skip|end`.
- Traductor: `qs ipc -p ~/proyectos/niri-shell call translate toggle` sobre el
  texto seleccionado. Necesita `ollama` (con un modelo) y `pypinyin`.
- Historial: botón en la pestaña Avisos o `> historial`.

## Límites

- El traductor solo habla con `127.0.0.1:11434` y rechaza modelos "cloud".
- La tarjeta del traductor no toma el teclado al aparecer: Esc funciona tras
  hacer clic en ella.
- El repo se deduce del programa en primer plano del terminal. Con varias
  ventanas de una misma kitty se toma el más reciente; en editores, la carpeta
  desde la que se abrieron.
- "Silenciar Discord" silencia sus flujos de salida de PipeWire. Si el shell se
  cierra a media sesión, lo restaura al volver.
