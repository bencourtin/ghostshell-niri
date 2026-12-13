# Historial del portapapeles (backlog 14)

Se abre con `> portapapeles` en el lanzador o
`qs ipc -p ~/proyectos/niri-shell call panels toggle clip`.

- Clic copia; Intro copia y cierra; ↑↓ elige, Ctrl+P fija, Ctrl+Supr borra.
- Guarda texto e imágenes: 100 entradas sin fijar, hasta 10 MB cada una. Las
  fijadas no se recortan ni se borran con «Borrar todo lo no fijado».

**Privacidad.** El historial queda en `~/.local/state/niri-shell/clipboard`,
legible solo por tu usuario, **sin cifrar**. No se guarda lo que un gestor de
contraseñas marca como sensible; lo que copies desde otro sitio (una terminal,
un editor) sí, aunque sea una clave: bórralo desde el panel.

Piezas: `scripts/clipboard.py` (almacén), `services/Clipboard.qml` (los dos
`wl-paste --watch`), `panels/ClipPanel.qml`.
