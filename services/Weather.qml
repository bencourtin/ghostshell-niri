pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "WeatherCalc.js" as Calc

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Weather: clima de dos ciudades desde Open-Meteo (sin clave de API).
//
// Por cada ciudad se piden dos cosas, como mucho cada 15 min (Config.weather.refresh):
//   * pronóstico  api.open-meteo.com/v1/forecast       (ahora, por hora, por día)
//   * aire        air-quality-api.open-meteo.com/v1/air-quality  (AQI y contaminantes)
//
// Se pide siempre en métrico y se guarda tal cual en
// ~/.local/state/niri-shell/weather-cache.json. Las unidades se aplican al armar
// los datos: cambiarlas no gasta otra consulta, y sin red se ve lo último.
//
// Weather.cities[0] (casa) y [1], ya en las unidades elegidas:
//   { name, ok, updated, offsetSec, lat,
//     current: {temp, feels, code, isDay, wind, gusts, windDir, humidity, dew,
//               pressure, trend, visibility, clouds, uv, rain (mm/h),
//               windKmh, gustsKmh, aqi, pm25, pm10, o3, no2 (null sin datos)}
//     today: {max, min, rain (%), mm},   sun: [{rise, set}] desde hoy
//     days:  [{date, code, max, min, maxC, minC, rain}]          (7 días)
//     hours: [{iso, time, code, isDay, temp, wind, gusts, windKmh, gustsKmh,
//              uv, rain}]                                         (24 h desde ahora)
//     dayHours: las 24 horas de hoy (para el UV),  summary, advice, moon }
//
// Los cálculos sin red (luna, resumen, consejos, niveles) están en WeatherCalc.js.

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
        const speed = c.windKmh, gusts = c.gustsKmh;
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

    // ---------- unidades ----------
    readonly property bool imperial: Config.general.units === "imperial"
    readonly property string tempU: Config.weather.tempUnit || (imperial ? "f" : "c")
    readonly property string windU: Config.weather.windUnit || (imperial ? "mph" : "kmh")
    readonly property string pressureU: Config.weather.pressureUnit
    readonly property string windUnit: Calc.WIND[windU] ?? "km/h"
    readonly property string pressureUnit: Calc.PRESSURE[pressureU] ?? "hPa"

    // ---------- descarga ----------
    readonly property int everyMs: Math.max(15, Config.weather.refresh) * 60000
    // Las dos ciudades de la configuración, en orden.
    readonly property var places: [
        {name: Config.weather.city, lat: Config.weather.latitude, lon: Config.weather.longitude},
        {name: Config.weather.city2, lat: Config.weather.latitude2, lon: Config.weather.longitude2}
    ]
    property var raw: ({})          // "lat,lon" -> {at, f, a}: la respuesta sin tocar
    property var busy: ({})         // consultas en curso, para no repetirlas
    function key(p): string { return p.lat + "," + p.lon; }

    // Pide lo que falte o esté viejo; lo demás solo se vuelve a armar (la hora
    // avanza aunque no haya red).
    function refresh() {
        for (const p of places)
            if (Date.now() - (raw[key(p)]?.at ?? 0) >= everyMs - 5000)
                fetchCity(p);
        rebuild();
    }

    function get(url: string, done) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            if (xhr.status === 200) {
                try {
                    data = JSON.parse(xhr.responseText);
                } catch (e) {}
            }
            if (!data)
                console.warn("Weather: falló", url.split("?")[0], xhr.status);
            done(data);
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function fetchCity(p) {
        const k = key(p);
        // Una consulta colgada (suspensión, red caída) no bloquea para siempre.
        if (Date.now() - (busy[k] ?? 0) < 50000)
            return;
        busy[k] = Date.now();
        const q = `latitude=${p.lat}&longitude=${p.lon}&timezone=auto`;
        // past_days=1: de madrugada, la tendencia de presión mira a ayer.
        const fc = "https://api.open-meteo.com/v1/forecast?" + q + "&past_days=1&forecast_days=7"
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,dew_point_2m,pressure_msl,visibility,cloud_cover,wind_speed_10m,wind_gusts_10m,wind_direction_10m,precipitation,uv_index,weather_code,is_day"
            + "&hourly=temperature_2m,weather_code,is_day,wind_speed_10m,wind_gusts_10m,precipitation_probability,precipitation,uv_index,pressure_msl"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset";
        const aq = "https://air-quality-api.open-meteo.com/v1/air-quality?" + q + "&current=us_aqi,pm2_5,pm10,ozone,nitrogen_dioxide";
        get(fc, f => {
            if (!f?.hourly?.time || !f.daily?.time || !f.current) {
                delete busy[k];
                return;
            }
            get(aq, a => {
                delete busy[k];
                // Sin respuesta del aire se conserva la anterior si es de hace poco.
                const old = root.raw[k];
                const air = a?.current ?? (old && Date.now() - old.at < 3 * 3600000 ? old.a : null);
                // Solo se guardan las ciudades en uso.
                const next = {};
                for (const place of root.places)
                    if (root.raw[root.key(place)])
                        next[root.key(place)] = root.raw[root.key(place)];
                next[k] = {at: Date.now(), f, a: air};
                root.raw = next;
                cache.setText(JSON.stringify(next));
                root.rebuild();
            });
        });
    }

    FileView {
        id: cache
        path: Quickshell.env("HOME") + "/.local/state/niri-shell/weather-cache.json"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: {
        try {
            root.raw = JSON.parse(cache.text()) ?? {};
        } catch (e) {}     // sin caché o dañada: se pide de nuevo
        refresh();
    }

    // ---------- armar los datos ----------
    function rebuild() {
        root.cities = places.map(p => {
            const r = root.raw[key(p)];
            try {
                return r ? build(p, r) : empty(p.name);
            } catch (e) {
                console.warn("Weather: datos inesperados de", p.name, e);
                return empty(p.name);
            }
        });
    }

    function build(p, r): var {
        const f = r.f, a = r.a, H = f.hourly, D = f.daily, c = f.current;
        const t = v => Calc.temp(v ?? 0, root.tempU), w = v => Calc.wind(v ?? 0, root.windU);
        const offset = f.utc_offset_seconds;
        const now = Calc.localIso(Date.now(), offset), date = now.slice(0, 10);

        const hour = i => ({
            iso: H.time[i],
            time: H.time[i].slice(11, 16),
            code: H.weather_code[i] ?? 0,
            isDay: H.is_day[i] === 1,
            temp: t(H.temperature_2m[i]),
            tempC: H.temperature_2m[i] ?? 0,
            wind: w(H.wind_speed_10m[i]),
            gusts: w(H.wind_gusts_10m[i]),
            windKmh: H.wind_speed_10m[i] ?? 0,
            gustsKmh: H.wind_gusts_10m[i] ?? 0,
            uv: H.uv_index[i] ?? 0,
            rain: H.precipitation_probability[i] ?? 0,
            mm: H.precipitation[i] ?? 0
        });
        // La hora en curso cuenta como «ahora»: empieza en ella.
        const at = H.time.indexOf(now.slice(0, 13) + ":00");
        if (at < 0)
            return empty(p.name);           // caché tan vieja que ya no llega a hoy
        const hours = [], dayHours = [];
        for (let i = at; i < Math.min(at + 24, H.time.length); i++)
            hours.push(hour(i));
        for (let i = 0; i < H.time.length; i++)
            if (H.time[i].startsWith(date))
                dayHours.push(hour(i));

        const first = Math.max(0, D.time.indexOf(date));
        const days = [];
        for (let i = first; i < Math.min(first + 7, D.time.length); i++)
            days.push({
                date: D.time[i],
                code: D.weather_code[i] ?? 0,
                max: t(D.temperature_2m_max[i]),
                min: t(D.temperature_2m_min[i]),
                maxC: D.temperature_2m_max[i] ?? 0,
                minC: D.temperature_2m_min[i] ?? 0,
                rain: D.precipitation_probability_max[i] ?? 0
            });
        const sun = D.time.slice(first).map((_, i) => ({rise: D.sunrise?.[first + i] ?? "", set: D.sunset?.[first + i] ?? ""}));

        const pNow = H.pressure_msl[at], pOld = H.pressure_msl[at - 3];
        const trend = pNow && pOld ? pNow - pOld : null;
        const left = hours.filter(h => h.iso.startsWith(date)), night = hours.slice(0, 12);
        const isDay = c.is_day === 1;
        // De madrugada el próximo máximo es el de hoy; de noche, el de mañana.
        const early = now < (sun[0]?.rise || date + "T06:00");
        const facts = {
            isDay, unit: root.tempU, tempC: c.temperature_2m, humidity: c.relative_humidity_2m,
            tonightC: night.length ? Math.min(...night.map(h => h.tempC)) : null,
            nextMaxC: (early ? days[0] : days[1])?.maxC ?? null, nextIsToday: early,
            gusts: c.wind_gusts_10m ?? 0, aqi: a?.us_aqi ?? null, next: left,
            night: night.map(h => ({iso: h.iso, rain: h.rain, gusts: h.gustsKmh}))
        };
        return {
            name: p.name,
            ok: true,
            updated: r.at,
            offsetSec: offset,
            lat: p.lat,
            current: {
                temp: t(c.temperature_2m),
                feels: t(c.apparent_temperature),
                code: c.weather_code,
                isDay,
                wind: w(c.wind_speed_10m),
                gusts: w(c.wind_gusts_10m),
                windKmh: c.wind_speed_10m ?? 0,
                gustsKmh: c.wind_gusts_10m ?? 0,
                windDir: c.wind_direction_10m ?? 0,
                humidity: c.relative_humidity_2m,
                dew: t(c.dew_point_2m),
                pressure: Calc.pressure(c.pressure_msl, root.pressureU),
                trend: Calc.trendText(trend, root.pressureU),
                visibility: (c.visibility ?? 0) / 1000,
                clouds: c.cloud_cover ?? 0,
                uv: c.uv_index ?? 0,
                // precipitation es la suma del intervalo (900 s): a mm por hora.
                rain: (c.precipitation ?? 0) * 3600 / (c.interval || 900),
                aqi: a?.us_aqi ?? null,
                pm25: a?.pm2_5 ?? null,
                pm10: a?.pm10 ?? null,
                o3: a?.ozone ?? null,
                no2: a?.nitrogen_dioxide ?? null
            },
            today: days.length ? {
                max: days[0].max,
                min: days[0].min,
                rain: Math.max(0, ...left.map(h => h.rain)),
                mm: dayHours.reduce((n, h) => n + h.mm, 0)
            } : null,
            days, hours, dayHours, sun,
            summary: Calc.summary(facts),
            advice: Calc.advice(facts),
            moon: Object.assign(Calc.moonPhase(Date.now()), Calc.moonTimes(Date.now(), offset, p.lat, p.lon))
        };
    }

    // Hora local de una ciudad en el instante `now` (se pasa un reloj para que
    // el texto avance solo).
    function localTime(city, now: date): string {
        if (!city?.ok)
            return "";
        const d = new Date(now.getTime() + city.offsetSec * 1000);
        return d.toISOString().slice(11, 16);
    }

    // Cada minuto se mira si toca pedir (y tras una suspensión se nota enseguida);
    // solo hay consulta cuando los datos cumplen `everyMs`. Si falla, se reintenta
    // al minuto siguiente mientras se sigue viendo lo último.
    Timer {
        interval: 60 * 1000
        running: true
        repeat: true
        onTriggered: {
            const h = Math.floor(Date.now() / 900000);
            const due = root.places.some(p => Date.now() - (root.raw[root.key(p)]?.at ?? 0) >= root.everyMs - 5000);
            if (due || h !== quarter)
                root.refresh();
            quarter = h;
        }
        property int quarter: 0
    }

    // Otra ciudad: se pide. Otras unidades: solo se vuelve a armar.
    readonly property string _places: JSON.stringify(places)
    on_PlacesChanged: Qt.callLater(refresh)
    readonly property string _units: [tempU, windU, pressureU].join()
    on_UnitsChanged: Qt.callLater(rebuild)
}
