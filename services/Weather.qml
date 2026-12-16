pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Weather: clima de dos ciudades desde Open-Meteo (sin clave de API).
//
// Por cada ciudad se piden dos cosas cada 15 min:
//   * pronóstico  api.open-meteo.com/v1/forecast       (actual, por hora, por día)
//   * aire        air-quality-api.open-meteo.com/v1/air-quality  (US AQI por hora)
//
// Resultado, ya listo para la interfaz: Weather.cities[0] (casa) y [1]:
//   { name, ok, updated, current: {temp, feels, code, isDay, wind, humidity},
//     current también: rain (mm/h), gusts; sun: [{rise, set}] (hora local)
//     today: {max, min}, offsetSec (zona horaria de la ciudad),
//     days:  [{date, code, max, min, aqi, wind}]          (6 días)
//     hours: [{time, code, isDay, temp, aqi, wind}]       (6 horas desde ahora) }
//
// Weather.describe(code) / glyph(code, isDay) traducen el código WMO.

Singleton {
    id: root

    property var cities: [empty(Config.weather.city), empty(Config.weather.city2)]
    readonly property var home: cities[0]

    function empty(name: string): var {
        return {
            name,
            ok: false,
            updated: 0,
            current: null,
            today: null,
            days: [],
            hours: [],
            offsetSec: 0
        };
    }

    // ---------- códigos WMO ----------
    function describe(code: int): string {
        if (code === 0) return "Despejado";
        if (code <= 2) return "Parcialmente nublado";
        if (code === 3) return "Nublado";
        if (code <= 48) return "Niebla";
        if (code <= 55) return "Llovizna";
        if (code <= 57) return "Llovizna helada";
        if (code <= 65) return "Lluvia";
        if (code <= 67) return "Lluvia helada";
        if (code <= 77) return "Nieve";
        if (code <= 82) return "Chubascos";
        if (code <= 86) return "Chubascos de nieve";
        return "Tormenta";
    }
    // Ícono estático (icons/) para listas; widget, isla y barra usan WeatherScene.
    function icon(code: int, isDay: bool): string {
        if (code === 0) return isDay ? "sun" : "moon";
        if (code <= 2) return isDay ? "partly" : "cloud";
        if (code === 3) return "cloud";
        if (code <= 48) return "fog";
        if (code <= 67) return "rain";
        if (code <= 77) return "snow";
        if (code <= 82) return "rain";
        if (code <= 86) return "snow";
        return "storm";
    }
    function isRain(code: int): bool {
        return (code >= 51 && code <= 67) || (code >= 80 && code <= 82) || code >= 95;
    }

    // ---------- escena animada ----------
    // Traduce los datos a lo que dibuja WeatherScene. Umbrales ajustables.
    //   cond: 0 despejado, 1 parcial, 2 nublado, 3 lluvia, 4 tormenta,
    //         5 nieve, 6 granizo, 7 niebla, 8 viento
    //   tod:  0 amanecer, 1 día, 2 atardecer, 3 noche
    function scene(city, nowMs: real): var {
        const c = city.current;
        const toKmh = Config.general.units === "imperial" ? 1.609 : 1;
        const speed = c.wind * toKmh, gusts = c.gusts * toKmh;
        const wind = speed > 35 ? 2 : speed >= 15 ? 1 : 0;
        const code = c.code;
        let cond = code === 0 ? 0 : code <= 2 ? 1 : code === 3 ? 2 : code <= 48 ? 7 : code <= 67 ? 3 : code <= 77 ? 5 : code <= 82 ? 3 : code <= 86 ? 5 : code === 95 ? 4 : 6;
        if (code <= 2 && gusts > 50)
            cond = 8;
        return {
            cond,
            tod: timeOfDay(city, nowMs),
            intensity: c.rain > 4 ? 2 : c.rain >= 1 ? 1 : 0,
            wind: cond === 8 ? 2 : wind
        };
    }
    // Amanecer y atardecer: a menos de 45 min de la salida o la puesta del sol
    // de esa ciudad. Sin datos del día, se usa is_day.
    function timeOfDay(city, nowMs: real): int {
        const local = new Date(nowMs + city.offsetSec * 1000).toISOString();
        const sun = (city.sun ?? []).find(s => s.rise.startsWith(local.slice(0, 10)));
        if (!sun)
            return city.current.isDay ? 1 : 3;
        const min = s => Number(s.slice(11, 13)) * 60 + Number(s.slice(14, 16));
        const now = min(local), rise = min(sun.rise), set = min(sun.set);
        if (Math.abs(now - rise) <= 45)
            return 0;
        if (Math.abs(now - set) <= 45)
            return 2;
        return now > rise && now < set ? 1 : 3;
    }

    // ---------- descarga ----------
    function refresh() {
        fetchCity(0, Config.weather.latitude, Config.weather.longitude, Config.weather.city);
        fetchCity(1, Config.weather.latitude2, Config.weather.longitude2, Config.weather.city2);
    }

    function get(url: string, done) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status === 200) {
                try {
                    done(JSON.parse(xhr.responseText));
                    return;
                } catch (e) {}
            }
            console.warn("Weather: falló", url.split("?")[0], xhr.status);
            done(null);
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function fetchCity(idx: int, lat: real, lon: real, name: string) {
        // Ajustes > General > Unidades: imperiales = °F y mph.
        const imp = Config.general.units === "imperial";
        const q = `latitude=${lat}&longitude=${lon}&timezone=auto`;
        const u = imp ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : "";
        const fc = "https://api.open-meteo.com/v1/forecast?" + q + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m,precipitation,wind_gusts_10m" + "&hourly=temperature_2m,weather_code,is_day,wind_speed_10m" + "&daily=weather_code,temperature_2m_max,temperature_2m_min,wind_speed_10m_max,sunrise,sunset" + "&forecast_days=7" + u;
        const aq = "https://air-quality-api.open-meteo.com/v1/air-quality?" + q + "&hourly=us_aqi&forecast_days=6";

        get(fc, f => {
            if (!f)
                return;
            get(aq, a => build(idx, name, f, a));
        });
    }

    function build(idx: int, name: string, f, a) {
        const H = f.hourly, D = f.daily, A = a?.hourly ?? null;
        // AQI por hora indexado por "YYYY-MM-DDTHH:00".
        const aqiAt = {};
        if (A)
            A.time.forEach((t, i) => aqiAt[t] = A.us_aqi[i]);

        // "Por hora" empieza en la próxima hora (current.time viene en hora local).
        let start = H.time.findIndex(t => t > f.current.time);
        if (start < 0)
            start = 0;
        const hours = [];
        for (let i = start; i < Math.min(start + 6, H.time.length); i++)
            hours.push({
                time: H.time[i].slice(11, 16),
                code: H.weather_code[i],
                isDay: H.is_day[i] === 1,
                temp: Math.round(H.temperature_2m[i]),
                wind: Math.round(H.wind_speed_10m[i]),
                aqi: aqiAt[H.time[i]] ?? null
            });

        const days = [];
        for (let i = 0; i < Math.min(6, D.time.length); i++) {
            // AQI del día = máximo de sus horas.
            let max = null;
            for (const k in aqiAt)
                if (k.startsWith(D.time[i]) && aqiAt[k] !== null)
                    max = Math.max(max ?? 0, aqiAt[k]);
            days.push({
                date: D.time[i],
                code: D.weather_code[i],
                max: Math.round(D.temperature_2m_max[i]),
                min: Math.round(D.temperature_2m_min[i]),
                wind: Math.round(D.wind_speed_10m_max[i]),
                aqi: max
            });
        }

        const c = f.current;
        const city = {
            name,
            ok: true,
            updated: Date.now(),
            offsetSec: f.utc_offset_seconds,
            current: {
                temp: Math.round(c.temperature_2m),
                feels: Math.round(c.apparent_temperature),
                code: c.weather_code,
                isDay: c.is_day === 1,
                wind: Math.round(c.wind_speed_10m),
                humidity: c.relative_humidity_2m,
                // precipitation es la suma del intervalo (900 s): a mm por hora.
                rain: (c.precipitation ?? 0) * 3600 / (c.interval || 900),
                gusts: c.wind_gusts_10m ?? 0
            },
            today: days.length ? {
                max: days[0].max,
                min: days[0].min
            } : null,
            days,
            hours,
            sun: D.time.map((t, i) => ({rise: D.sunrise?.[i] ?? "", set: D.sunset?.[i] ?? ""}))
        };
        const copy = root.cities.slice();
        copy[idx] = city;
        root.cities = copy;
    }

    // Hora local de una ciudad en el instante `now` (se pasa un reloj para que
    // el texto avance solo).
    function localTime(city, now: date): string {
        if (!city?.ok)
            return "";
        const d = new Date(now.getTime() + city.offsetSec * 1000);
        return d.toISOString().slice(11, 16);
    }

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // Al iniciar sesión la red puede no estar lista: mientras falte alguna
    // ciudad, reintentar cada minuto en vez de esperar los 15.
    Timer {
        interval: 60 * 1000
        running: root.cities.some(c => !c.ok)
        repeat: true
        onTriggered: root.refresh()
    }

    // Si cambian las coordenadas en la config, volver a pedir.
    readonly property string _key: [Config.weather.latitude, Config.weather.longitude, Config.weather.latitude2, Config.weather.longitude2, Config.general.units].join(",")
    readonly property string windUnit: Config.general.units === "imperial" ? "mph" : "km/h"
    on_KeyChanged: Qt.callLater(refresh)
}
