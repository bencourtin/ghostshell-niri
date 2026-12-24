# Clima

## Panel (punto 14)

Se abre con el chip de la barra, Mod+Shift+W o
`qs ipc -p ~/Projects/niri-shell call panels toggle side:clima`.

| Sección | Qué muestra |
|---|---|
| Hoy | una frase, consejos y ocho datos |
| Semana | siete días con su rango y las próximas 24 horas |
| Aire y viento | AQI con contaminantes, brújula y 12 horas de viento |
| Sol y luna | arco del sol, UV alto, hora dorada, fase y horas de la luna |

En Ajustes > Clima: ciudades (con buscador), unidades, qué secciones se ven y cada
cuánto se pide.

- **Datos:** Open-Meteo, sin clave. Una consulta por ciudad cada 15 minutos como
  mucho. La respuesta se guarda en `~/.local/state/niri-shell/weather-cache.json`;
  sin red se ve lo último con su hora, y se reintenta cada minuto.
- **Qué sale del equipo:** las coordenadas de las dos ciudades y, al buscar una, el
  nombre escrito.
- **En el equipo** (`services/WeatherCalc.js`, sin red ni IA): resumen, consejos,
  tendencia de presión, hora dorada, mediodía solar y luna. La luna sale a unos 2
  minutos de las horas del Observatorio Naval de EE. UU.
- **Presión al nivel del mar** (`pressure_msl`), como en las apps del tiempo. El
  handoff citaba `surface_pressure`, que en Santiago marca unos 950 hPa.
- Los colores de UV y AQI son fijos porque tienen significado; el resto es del tema.

Pruebas: `node tests/weather.test.js`.

## Clima animado

El fondo del panel Clima y los círculos de la isla y de la barra dibujan el
tiempo actual (referencia: `clima.dc.html`).

Se configura en Ajustes > Barra e islas > **Clima animado** (sí/no) e
**Intensidad de efectos**: completa, reducida (menos partículas, 15 fps) o fija.
Queda fija también en modo juego y con las animaciones del shell apagadas.

### Cómo funciona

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

### Límites

- La isla muestra el círculo solo en reposo con reloj, no mientras suena música
  ni con la barra vertical.
- La tarjeta de clima del dashboard sigue como antes.
