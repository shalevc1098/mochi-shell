pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Weather from Open-Meteo (no API key). Location comes from weather.location (a city name) or,
// when that's empty, a rough IP-based guess.
Singleton {
    id: root

    property bool ready: false
    property string place: ""
    // the typed city wasn't found: shown in Settings (the last good weather stays up meanwhile)
    property string notFound: ""
    property real lat: NaN
    property real lon: NaN
    property real temp: 0
    property real feels: 0
    property int code: 0
    property bool isDay: true
    property real wind: 0
    property real windDir: 0 // degrees, where it blows from
    property real uv: 0
    property int humidity: 0
    property var daily: [] // { date, code, max, min }
    property var hourly: [] // { time, code, temp }
    property string sunrise: ""
    property string sunset: ""
    readonly property string unit: Config.weather.fahrenheit ? "°F" : "°C"
    readonly property string windUnit: Config.weather.fahrenheit ? "mph" : "km/h"
    readonly property string windFrom: ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Math.round(windDir / 45) % 8]
    readonly property string icon: iconFor(code, isDay)
    readonly property string description: describe(code)

    function iconFor(c: int, day: bool): string {
        if (c === 0)
            return day ? "clear_day" : "clear_night";
        if (c <= 2)
            return day ? "partly_cloudy_day" : "partly_cloudy_night";
        if (c === 3)
            return "cloud";
        if (c === 45 || c === 48)
            return "foggy";
        if (c >= 51 && c <= 57)
            return "rainy_light";
        if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82))
            return "rainy";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86)
            return "weather_snowy";
        if (c >= 95)
            return "thunderstorm";
        return "cloud";
    }

    function describe(c: int): string {
        const map = {
            0: "Clear",
            1: "Mostly clear",
            2: "Partly cloudy",
            3: "Cloudy",
            45: "Fog",
            48: "Freezing fog",
            51: "Light drizzle",
            53: "Drizzle",
            55: "Heavy drizzle",
            56: "Freezing drizzle",
            57: "Freezing drizzle",
            61: "Light rain",
            63: "Rain",
            65: "Heavy rain",
            66: "Freezing rain",
            67: "Freezing rain",
            71: "Light snow",
            73: "Snow",
            75: "Heavy snow",
            77: "Snow grains",
            80: "Showers",
            81: "Showers",
            82: "Heavy showers",
            85: "Snow showers",
            86: "Snow showers",
            95: "Thunderstorm",
            96: "Thunderstorm, hail",
            99: "Thunderstorm, hail"
        };
        return map[c] ?? "-";
    }

    function get(url: string, done: var): void {
        // the query holds the place or its coordinates: log only the address before it
        const where = url.split("?")[0];
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status === 200) {
                try {
                    done(JSON.parse(xhr.responseText));
                } catch (e) {
                    console.warn("[mochi] weather: bad response from", where);
                    root.retryLater();
                }
            } else {
                console.warn("[mochi] weather: request failed", xhr.status, where);
                root.retryLater();
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    // a failed request (no network yet at login) is tried again soon, then less and less often
    property int retryDelay: 15000
    function retryLater(): void {
        if (retry.running)
            return;
        retry.interval = retryDelay;
        retryDelay = Math.min(retryDelay * 2, 600000);
        retry.start();
    }
    Timer {
        id: retry

        onTriggered: root.refresh()
    }

    function refresh(): void {
        retry.stop();
        if (!Config.weather.enabled || !Config.ready)
            return;
        const loc = Config.weather.location.trim();
        if (loc) {
            get(`https://geocoding-api.open-meteo.com/v1/search?count=1&name=${encodeURIComponent(loc)}`, d => {
                const r = d.results?.[0];
                if (!r) {
                    root.notFound = loc;
                    return console.warn("[mochi] weather: no place matches weather.location");
                }
                root.notFound = "";
                root.place = r.name;
                root.lat = r.latitude;
                root.lon = r.longitude;
                forecast();
            });
        } else {
            root.notFound = "";
            get("https://ipwho.is/", d => {
                if (!d.success)
                    return root.retryLater();
                root.place = d.city ?? "";
                root.lat = d.latitude;
                root.lon = d.longitude;
                forecast();
            });
        }
    }

    function forecast(): void {
        const unit = Config.weather.fahrenheit ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : "";
        get(`https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,wind_direction_10m,uv_index,relative_humidity_2m&hourly=temperature_2m,weather_code,is_day&forecast_hours=12&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset&forecast_days=6&timezone=auto${unit}`, d => {
            const c = d.current;
            root.temp = c.temperature_2m;
            root.feels = c.apparent_temperature;
            root.code = c.weather_code;
            root.isDay = c.is_day === 1;
            root.wind = c.wind_speed_10m;
            root.windDir = c.wind_direction_10m ?? 0;
            root.uv = c.uv_index ?? 0;
            root.humidity = c.relative_humidity_2m;
            root.daily = d.daily.time.map((t, i) => ({
                        date: t,
                        code: d.daily.weather_code[i],
                        max: d.daily.temperature_2m_max[i],
                        min: d.daily.temperature_2m_min[i]
                    }));
            root.hourly = d.hourly.time.map((t, i) => ({
                        time: t.slice(11, 16),
                        code: d.hourly.weather_code[i],
                        day: d.hourly.is_day[i] === 1,
                        temp: d.hourly.temperature_2m[i]
                    }));
            root.sunrise = d.daily.sunrise[0]?.slice(11, 16) ?? "";
            root.sunset = d.daily.sunset[0]?.slice(11, 16) ?? "";
            root.ready = true;
            root.retryDelay = 15000;
        });
    }

    readonly property string recipe: [Config.ready, Config.weather.enabled, Config.weather.location, Config.weather.fahrenheit].join("|")
    onRecipeChanged: kick.restart()

    Timer {
        id: kick

        interval: 500
        onTriggered: root.refresh()
    }

    Timer {
        interval: Math.max(5, Config.weather.refreshMinutes) * 60000
        running: Config.weather.enabled
        repeat: true
        onTriggered: root.refresh()
    }
}
