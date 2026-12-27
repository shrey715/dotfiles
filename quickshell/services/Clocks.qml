pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Timers, alarms and the time elsewhere. A timer is the moment it ends, not a count, so sleep can't stop it.
Singleton {
    id: root
    function start(): void {}
    property var timers: []          // { id, name, total, ends } and `left` instead of `ends` while it waits
    readonly property var alarms: Prefs.now.alarms      // { id, time, name, days, on, once }: days 0 to 6 from Sunday
    property var ringing: []         // { key, name, note }
    property double now: Date.now()
    property int watchers: 0         // something shows the seconds
    readonly property var running: timers.filter(t => t.ends)
    readonly property var next: running.reduce((a, b) => !a || b.ends < a.ends ? b : a, null)

    function left(t: var): real { return Math.max(0, t.ends ? t.ends - now : t.left); }
    function words(ms: real): string { const s = Math.ceil(ms / 1000), h = Math.floor(s / 3600), two = n => String(n).padStart(2, "0"); return (h ? h + ":" + two(Math.floor(s / 60) % 60) : String(Math.floor(s / 60))) + ":" + two(s % 60); }

    // ---- what you type: "25 min tea", "1h 20", "1:30", "90 s"
    function time(text: string): var {
        let rest = text.trim(), ms = 0, m;
        if ((m = /^(\d+):([0-5]\d)(?=\s|$)/.exec(rest))) { ms = (m[1] * 60 + Number(m[2])) * 60000; rest = rest.slice(m[0].length); }
        else {
            const part = /^(\d+(?:[.,]\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)?(?=\s|\d|$)\s*/i;
            let last = "";
            while ((m = part.exec(rest))) {
                const unit = (m[2] ?? (last === "h" || !last ? "m" : "")).toLowerCase()[0];
                if (!unit) break;
                ms += Number(m[1].replace(",", ".")) * ({ h: 3600000, m: 60000, s: 1000 })[unit];
                last = unit;
                rest = rest.slice(m[0].length);
                if (!m[2]) break;
            }
        }
        return ms >= 1000 && ms <= 360000000 ? { ms, name: rest.trim() } : null;
    }
    // "7:30 gym", "7 am", "19.45"
    function clock(text: string): var {
        const m = /^(\d{1,2})(?:[:.]([0-5]\d))?\s*(am|pm)?(?=\s|$)\s*(.*)$/i.exec(text.trim());
        if (!m || !m[2] && !m[3]) return null;
        let h = Number(m[1]);
        if (m[3]) { if (h < 1 || h > 12) return null; h = h % 12 + (m[3].toLowerCase() === "pm" ? 12 : 0); }
        return h < 24 ? { time: String(h).padStart(2, "0") + ":" + (m[2] ?? "00"), name: m[4].trim() } : null;
    }

    function set(ms: real, name: string): void { now = Date.now(); timers = [...timers, { id: String(now), name, total: ms, ends: now + ms }]; keep(); Ui.show({ kind: "words", icon: Icons.hourglass, text: (name || "Timer") + ", " + words(ms) }, 1800); }
    function hold(id: string): void { now = Date.now(); timers = timers.map(t => t.id !== id ? t : t.ends ? { id, name: t.name, total: t.total, left: left(t) } : { id, name: t.name, total: t.total, ends: now + t.left }); keep(); }
    function drop(id: string): void { timers = timers.filter(t => t.id !== id); keep(); }
    function alarm(time: string, name: string): void { Prefs.set("alarms", [...alarms, { id: String(Date.now()), time, name, days: [], on: true }]); arm(); }
    function change(id: string, what: var): void { Prefs.set("alarms", alarms.map(a => a.id === id ? Object.assign({}, a, what) : a)); }
    function forget(id: string): void { Prefs.set("alarms", alarms.filter(a => a.id !== id)); }
    function when(a: var): string {
        const d = a.days ?? [], day = i => Qt.locale().dayName(i, Locale.ShortFormat);
        return !d.length ? "Once" : d.length === 7 ? "Every day" : d.length === 5 && !d.includes(0) && !d.includes(6) ? "Weekdays" : d.length === 2 && d.includes(0) && d.includes(6) ? "Weekend" : [1, 2, 3, 4, 5, 6, 0].filter(i => d.includes(i)).map(day).join(" ");
    }

    function keep(): void { file.setText(JSON.stringify({ timers, checked })); arm(); }
    FileView {
        id: file
        path: Quickshell.statePath("clocks.json")
        printErrors: false
        blockLoading: true
        onLoaded: { try { const old = JSON.parse(text()); root.timers = Array.isArray(old.timers) ? old.timers : []; root.checked = old.checked || Date.now(); } catch (e) {} root.arm(); }
    }

    // ---- looking at the clock. Alarms count from the last look, so one that came while the laptop slept isn't lost.
    property double checked: Date.now()
    function due(a: var, from: real, to: real): bool {
        const [h, m] = String(a.time).split(":").map(Number);
        for (const t of [from, to]) {
            const d = new Date(t);
            d.setHours(h, m, 0, 0);
            if (d.getTime() > from && d.getTime() <= to && (!(a.days ?? []).length || a.days.includes(d.getDay()))) return to - d.getTime() < 3600000;
        }
        return false;
    }
    function look(): void {
        now = Date.now();
        const from = Math.min(checked, now), done = timers.filter(t => t.ends && t.ends <= now), up = alarms.filter(a => a.on && due(a, from, now));
        checked = now;
        for (const t of done) ring({ key: t.id, name: t.name || "Timer", note: words(t.total) });
        for (const a of up) ring({ key: a.id, name: a.name || "Alarm", note: a.time });
        if (done.length) timers = timers.filter(t => !done.includes(t));
        if (up.length) Prefs.set("alarms", alarms.map(a => up.includes(a) && !(a.days ?? []).length ? Object.assign({}, a, { on: false }) : a));
        if (done.length || up.length) keep(); else arm();
    }
    // Again at the next moment that matters, and at least once a minute, because the clock jumps after sleep.
    function arm(): void {
        const at = Date.now();
        let wait = running.length || alarms.some(a => a.on) ? 60000 : 0;
        if (next) wait = Math.min(wait, next.ends - at);
        if (wait && alarms.some(a => a.on)) wait = Math.min(wait, 60000 - at % 60000 + 40);
        if (watchers > 0 && running.length) wait = Math.min(wait, 1000 - (next.ends - at) % 1000 || 1000, 1000);
        tick.stop();
        if (wait) { tick.interval = Math.max(40, wait); tick.start(); }
    }
    Timer { id: tick; onTriggered: root.look() }
    onWatchersChanged: look()
    onAlarmsChanged: arm()

    // ---- ringing. Also when notifications are quiet, and for two minutes at most.
    function ring(what: var): void { ringing = [...ringing, what]; Ui.close(); end.restart(); }
    function stop(): void { ringing = []; }
    function later(): void { const what = ringing[0]; stop(); set(300000, what.name); }
    Timer { id: end; interval: 120000; onTriggered: { for (const r of root.ringing) Quickshell.execDetached(["notify-send", "-a", "Clock", r.name, r.note]); root.stop(); } }
    Process { id: bell; command: ["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]; onExited: pause.start() }
    Timer { id: pause; interval: 700; onTriggered: if (root.ringing.length) bell.running = true }
    onRingingChanged: if (ringing.length) { if (!bell.running) bell.running = true; } else bell.running = false

    // ---- elsewhere. QML doesn't know time zones, so `date` says how far each is from here.
    property var elsewhere: []       // { zone, name, off }: minutes from UTC
    readonly property var zones: Prefs.now.clocks
    onZonesChanged: seeZones()
    function seeZones(): void { if (zones.length) ask.running = true; else elsewhere = []; }
    Process {
        id: ask
        command: ["sh", "-c", 'for z in "$@"; do echo "$z $(TZ="$z" date +%z)"; done', "zones", ...root.zones.filter(z => /^[\w+\/-]+$/.test(z))]
        stdout: StdioCollector { onStreamFinished: root.elsewhere = text.trim().split("\n").filter(Boolean).map(l => { const [zone, off] = l.split(" "), s = off[0] === "-" ? -1 : 1; return { zone, name: zone.split("/").pop().replace(/_/g, " "), off: s * (Number(off.slice(1, 3)) * 60 + Number(off.slice(3, 5))) }; }) }
    }
    function there(z: var): var {
        const here = -new Date(now).getTimezoneOffset(), at = new Date(now + (z.off - here) * 60000), far = z.off - here, days = Math.round((new Date(at).setHours(0, 0, 0, 0) - new Date(now).setHours(0, 0, 0, 0)) / 86400000);
        const h = Math.floor(Math.abs(far) / 60), m = Math.abs(far) % 60;
        return { time: Prefs.clock(at), note: (days > 0 ? "Tomorrow, " : days < 0 ? "Yesterday, " : "") + (!far ? "same time" : [h ? h + " h" : "", m ? m + " min" : ""].filter(Boolean).join(" ") + (far > 0 ? " ahead" : " behind")) };
    }
}
