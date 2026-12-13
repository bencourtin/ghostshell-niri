# Captura, OCR y grabación (backlog 14)

Se abre con `> captura` en el lanzador o
`qs ipc -p ~/proyectos/niri-shell call panels toggle shot`. `Impr Pant` sigue
abriendo la herramienta de niri.

- **Región** (arrastrar), **Ventana** (la que tenía el foco) o **Pantalla**.
  Intro captura, Esc cancela.
- La imagen va a `~/Pictures/Screenshots` y al portapapeles; clic en el aviso
  para editarla con `satty`.
- **OCR:** lee el texto de la zona (español e inglés). Necesita
  `tesseract tesseract-data-spa tesseract-data-eng`.
- **Grabar:** región o pantalla, 60 fps, audio del sistema (sin micrófono), a
  `~/Videos/Recordings`. Se detiene desde la isla o con
  `qs ipc -p ~/proyectos/niri-shell call capture stop`. Necesita
  `gpu-screen-recorder`. Las zonas de menos de 128 px de alto salen con franjas
  negras: es el mínimo del codificador.

Piezas: `services/Capture.qml`, `panels/ShotLayer.qml`, `island/RecView.qml`,
`scripts/capture.py`.
