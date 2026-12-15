# Clima animado

El fondo del panel Clima y los círculos de la isla y de la barra dibujan el
tiempo actual (referencia: `clima.dc.html`).

Se configura en Ajustes > Barra e islas > **Clima animado** (sí/no) e
**Intensidad de efectos**: completa, reducida (menos partículas, 15 fps) o fija.
Queda fija también en modo juego y con las animaciones del shell apagadas.

## Cómo funciona

| Pieza | Qué hace |
|---|---|
| `services/Weather.qml` `scene()` | Traduce Open-Meteo a condición, intensidad, viento y hora del día. Ahí están los umbrales |
| `components/WeatherScene.qml` | Decide si anima o no y pasa los datos al shader |
| `shaders/weather.frag` | Dibuja todas las capas en un solo pase de GPU |
| `shaders/weather.vert` | Vertex shader mínimo (ver el comentario del archivo) |

Los `.qsb` compilados van en el repo. Tras editar un shader:

```sh
scripts/build-shaders.sh
```

Para ver una condición sin esperar al clima real, dale a la escena
`sample: ({cond: 4, tod: 3, intensity: 2, wind: 0})`.

## Límites

- La isla muestra el círculo solo en reposo con reloj, no mientras suena música
  ni con la barra vertical.
- La tarjeta de clima del dashboard sigue como antes.
