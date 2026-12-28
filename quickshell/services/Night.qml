pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Warmer colors in the evening. hyprsunset follows the times in hyprsunset.conf, which is written here, and the switch
// overrules it until then.
Singleton {
    id: root
    property bool on: false
    readonly property int warmth: Prefs.now.nightWarmth
    function toggle(): void {
        on = !on;
        Quickshell.execDetached(["hyprctl", "hyprsunset", ...(on ? ["temperature", String(warmth)] : ["identity"])]);
    }
    function preview(): void { soon.restart(); }
    Timer { id: soon; interval: 80; onTriggered: Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(root.warmth)]) }
    function refresh(): void { look.running = true; }
    Component.onCompleted: refresh()
    Process { id: look; command: ["hyprctl", "hyprsunset", "identity", "get"]; stdout: StdioCollector { onStreamFinished: root.on = text.trim() === "false" } }

    // ---- the times

    function write(): void { file.setText(text()); again.restart(); }
    // Later, so a new warmth can be seen for a moment by day too.
    Timer { id: again; interval: 2500; onTriggered: Quickshell.execDetached(["systemctl", "--user", "restart", "hyprsunset"]) }
    FileView { id: file; path: Prefs.home + "/.config/hypr/hyprsunset.conf"; printErrors: false }
    // From when to when it is night: your times, or sunset to sunrise in your city. Worked out here, so nobody is asked.
    property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    onTodayChanged: if (Prefs.now.nightMode === "sun") write()
    Timer { interval: 600000; repeat: true; running: Prefs.now.nightMode === "sun"; onTriggered: root.today = Qt.formatDate(new Date(), "yyyy-MM-dd") }
    readonly property var hours: {
        today;
        const sun = Prefs.now.nightMode === "sun" && Prefs.now.place ? sunlight(Number(Prefs.now.place.x), Number(Prefs.now.place.y), new Date()) : null;
        return sun ? { from: sun.set, to: sun.rise } : { from: Prefs.now.nightFrom, to: Prefs.now.nightTo };
    }
    // The usual almanac formula, right to a minute or two. Nothing near the poles, where the sun may not set.
    function sunlight(lat: real, lon: real, date: var): var {
        if (!Number.isFinite(lat) || !Number.isFinite(lon)) return null;
        const rad = Math.PI / 180, day = Math.floor((Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) - Date.UTC(2000, 0, 1, 12)) / 864e5 + 0.5);
        const noon = day - lon / 360, m = (357.5291 + 0.98560028 * noon) % 360;
        const c = 1.9148 * Math.sin(m * rad) + 0.02 * Math.sin(2 * m * rad) + 0.0003 * Math.sin(3 * m * rad), l = (m + c + 180 + 102.9372) % 360;
        const transit = 2451545 + noon + 0.0053 * Math.sin(m * rad) - 0.0069 * Math.sin(2 * l * rad);
        const tilt = Math.asin(Math.sin(l * rad) * Math.sin(23.4397 * rad));
        const w = (Math.sin(-0.833 * rad) - Math.sin(lat * rad) * Math.sin(tilt)) / (Math.cos(lat * rad) * Math.cos(tilt));
        if (Math.abs(w) > 1) return null;
        const half = Math.acos(w) / rad / 360, at = j => Qt.formatTime(new Date((j - 2440587.5) * 864e5), "HH:mm");
        return { rise: at(transit - half), set: at(transit + half) };
    }
    function text(): string {
        const min = t => { const x = /^(\d\d):(\d\d)$/.exec(t); return x ? x[1] * 60 + Number(x[2]) : 0; }, day = Number(Prefs.now.nightDay) || 6500, warm = Number(Prefs.now.nightWarmth) || 5000;
        const one = (at, k) => { const t = (at + 2880) % 1440; return { t, text: `profile {\n    time = ${Math.floor(t / 60)}:${String(t % 60).padStart(2, "0")}\n    ${k >= 6500 ? "identity = true" : `temperature = ${Math.round(k)}`}\n}\n` }; };
        if (Prefs.now.nightOn !== true) return "# Written by the Settings window\n" + one(0, day).text;
        if (Prefs.now.nightMode === "always") return "# Written by the Settings window\n" + one(0, warm).text;
        // hyprsunset changes at once. A slow change is a row of small ones, five minutes apart.
        const steps = Math.max(1, Math.round((Number(Prefs.now.nightFade) || 0) / 5)), out = [];
        for (let i = 1; i <= steps; i++) {
            const part = i / steps, back = (steps - i) * 5;
            out.push(one(min(hours.to) - back, warm + (day - warm) * part), one(min(hours.from) - back, day + (warm - day) * part));
        }
        return "# Written by the Settings window\n" + out.sort((a, b) => a.t - b.t).map(o => o.text).join("\n");
    }
}
