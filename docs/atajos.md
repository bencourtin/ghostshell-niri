# Chuleta de atajos (backlog 14)

Se abre con `> atajos` en el lanzador, desde Ajustes > Atajos > Mapa de atajos, o
`qs ipc -p ~/proyectos/niri-shell call panels toggle keys`. Esc o un clic fuera
la cierran; ↑ ↓ y RePág/AvPág desplazan; el buscador mira descripción, teclas y
acción.

- Lee `binds` de la config de niri cada vez que se abre, siguiendo sus
  `include`. No la modifica.
- La descripción es el `hotkey-overlay-title`; si no hay, una en español según
  la acción. `hotkey-overlay-title=null` oculta el atajo, igual que en niri.
- Los atajos con la misma descripción comparten fila (`Mod+←↓↑→ HJKL`).

Piezas: `scripts/niri-binds.py` (lector de KDL), `services/Binds.qml` (lo
ejecuta), `services/Binds.js` (agrupa y filtra), `panels/KeysPanel.qml`.
