# Iconos

Un solo componente: `components/Icon.qml` (`name`, `size`, `color`). Carga
`icons/white/<name>.svg` y lo tiñe con `MultiEffect`, así sigue a Matugen.
Nombres, grupos y nombre en español: `icons/icons.json`.

Reglas para agregar uno: rejilla de 24, trazo 1.75, puntas y uniones redondas,
sin relleno, unos 2 px de margen, trazo blanco. Los puntos son trazos de largo
cero (`M12 19h.01`).

Añadidos a los 97 del handoff, porque faltaban: `chevron-left`, `volume-low`,
`camera`, `star`, `edit`, `send`, `calculator`.

No van por aquí: íconos de apps y de la bandeja (los de cada app, sin
redibujar), el clima animado (`WeatherScene`), el botón de IA (`AiIcon`, con
sus variantes elegibles) y las teclas escritas como texto en atajos y ayudas.
El greeter conserva sus propios trazos (`greeter/Icon.qml`).
