# Indicadores de privacidad (backlog 14)

Cuando algo usa el micrófono (naranja), la cámara (verde) o la pantalla (morado)
aparecen puntos a la derecha de la isla central. Al pulsarlos se ve qué programa
es. También `> privacidad` en el lanzador.

- **Micrófono:** enlaces activos de PipeWire. «Silenciar» silencia la entrada
  predeterminada; el programa la sigue teniendo abierta. El visualizador de
  música no cuenta: escucha los altavoces.
- **Pantalla:** lo que informa niri. «Cortar» usa `niri msg action stop-cast`
  (solo transmisiones de PipeWire). La grabación propia tiene su aviso «REC».
- **Cámara:** programas propios con `/dev/video*` abierto, comprobado cada 3 s.
  No se puede cortar desde aquí.

Piezas: `services/Privacy.qml`, `island/PrivacyView.qml`, `scripts/privacy.py`,
los eventos `Cast*` en `services/Niri.qml`.
