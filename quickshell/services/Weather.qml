pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The weather where you said you are, from open-meteo.com. It asks for nothing until you pick a place.
Singleton {
    id: root
    readonly property var place: Prefs.now.place      // { name, x, y } or null
    property var now: null                            // { warm, feels, word, icon }
    property var days: []                             // { day, high, low, icon, rain }
    property var hours: []                            // { hour, warm, icon }
    property double asked: 0

    // The world's weather codes, in few words.
    function look(code: int, day: bool): var {
        if (code === 0) return { word: "Clear", icon: day ? Icons.sun : Icons.moon };
        if (code <= 2) return { word: "Partly cloudy", icon: day ? Icons.partly : Icons.cloud };
        if (code === 3) return { word: "Cloudy", icon: Icons.cloud };
        if (code <= 48) return { word: "Fog", icon: Icons.fog };
        if (code <= 57) return { word: "Drizzle", icon: Icons.rain };
        if (code <= 67 || code >= 80 && code <= 82) return { word: "Rain", icon: Icons.rain };
        if (code <= 77 || code === 85 || code === 86) return { word: "Snow", icon: Icons.snow };
        return { word: "Thunderstorm", icon: Icons.storm };
    }
    function refresh(): void { if (place && !get.running) get.running = true; }
    onPlaceChanged: { now = null; days = []; hours = []; if (place) again.restart(); }
    Timer { id: again; interval: 100; onTriggered: root.refresh() }
    // Also soon after the laptop wakes up.
    Timer { interval: 60000; repeat: true; running: root.place !== null; triggeredOnStart: true; onTriggered: if (Date.now() - root.asked > 1800000) root.refresh() }

    Process {
        id: get
        command: ["curl", "-sf", "--max-time", "15", `https://api.open-meteo.com/v1/forecast?latitude=${Number(root.place?.x) || 0}&longitude=${Number(root.place?.y) || 0}&current=temperature_2m,apparent_temperature,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=6&timezone=auto`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const all = JSON.parse(text), c = all.current;
                    root.now = Object.assign({ warm: Math.round(c.temperature_2m), feels: Math.round(c.apparent_temperature) }, root.look(c.weather_code, c.is_day === 1));
                    root.days = all.daily.time.map((t, i) => ({ day: new Date(t + "T12:00").toLocaleDateString(Qt.locale(), "ddd"), high: Math.round(all.daily.temperature_2m_max[i]), low: Math.round(all.daily.temperature_2m_min[i]), icon: root.look(all.daily.weather_code[i], true).icon, rain: all.daily.precipitation_probability_max[i] ?? 0 }));
                    const from = all.hourly.time.findIndex(t => t.slice(0, 13) === c.time.slice(0, 13));
                    root.hours = [3, 6, 9, 12].map(h => from + h).filter(i => all.hourly.time[i]).map(i => ({ hour: all.hourly.time[i].slice(11, 16), warm: Math.round(all.hourly.temperature_2m[i]), icon: root.look(all.hourly.weather_code[i], all.hourly.is_day[i] === 1).icon }));
                    root.asked = Date.now();
                } catch (e) { }
            }
        }
    }

    // ---- finding a place

    property var places: []
    function find(name: string): void {
        search.words = name.trim();
        if (search.words.length < 2) { places = []; return; }
        pause.restart();
    }
    Timer { id: pause; interval: 350; onTriggered: search.running = true }
    Process {
        id: search
        property string words
        command: ["curl", "-sfG", "--max-time", "10", "https://geocoding-api.open-meteo.com/v1/search", "--data-urlencode", "name=" + words, "-d", "count=6"]
        stdout: StdioCollector { onStreamFinished: { try { root.places = (JSON.parse(text).results ?? []).map(p => ({ name: p.name, more: [p.admin1, p.country].filter(Boolean).join(", "), x: p.latitude, y: p.longitude })); } catch (e) { root.places = []; } } }
    }
}
