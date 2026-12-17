# Notificaciones

Tarjetas arriba a la derecha (`notificaciones.dc.html`), en el monitor con foco.

| Nivel | Cuándo | Tiempo |
|---|---|---|
| Info | todo lo demás | 6 s |
| Mensaje | apps de mensajería, categoría `im` o `email` | 6 s |
| Listo | categoría `*.complete` | 4 s |
| Atención | categoría `*.error` | 9 s |
| Crítico | urgencia crítica | hasta cerrarla |

Forzar un nivel:

```sh
notify-send -h string:x-niri-level:warn "GPU" "83 °C"
```

- El tiempo se pausa con el puntero encima. Ajustes > Notificaciones >
  Duración lo escala (5 s = la tabla; "hasta cerrar" en General, ninguna se va).
- Cerrar una tarjeta no descarta la notificación: queda en Avisos.
- Se ven como máximo 4 (Ajustes > Máximo visibles).
- No molestar: solo las críticas; la isla cuenta las retenidas.
- La isla resume las tarjetas en pantalla (cantidad, último título y color del
  nivel más grave); clic abre Avisos. Se apaga con "Resumen en la isla".
- "Ocultar vista previa de mensajes" deja "Mensaje nuevo" en la tarjeta.
- Con movimiento reducido no hay entrada ni anillo.

Piezas: `services/Toasts.qml`, `components/Toast.qml`, `panels/ToastLayer.qml`,
`island/AlertBar.qml`.
