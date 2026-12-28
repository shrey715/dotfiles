pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

// How long each app had the focus, by day. Only the names of the apps are kept, on this computer, for five weeks. Two
// minutes without the mouse or the keyboard don't count, unless a video or the like keeps the screen on.
Singleton {
    id: root
    property var days: ({})          // { "2026-12-28": { firefox: seconds } }
    readonly property string app: ToplevelManager.activeToplevel?.appId ?? ""
    readonly property bool live: Prefs.now.screenTime && !idle.isIdle && app !== ""
    property string on: ""
    property real since: 0
    function start(): void {}

    IdleMonitor { id: idle; enabled: Prefs.now.screenTime; timeout: 120; respectInhibitors: true }
    onAppChanged: count(false)
    onLiveChanged: count(true)
    Timer { interval: 60000; repeat: true; running: root.live; onTriggered: root.count(true) }

    function count(write: bool): void {
        const now = Date.now(), s = (now - since) / 1000;
        // More than that, and the computer was asleep.
        if (on && s > 0 && s < 150) {
            const day = Qt.formatDate(new Date(), "yyyy-MM-dd"), old = days[day] ?? {};
            days = Object.assign({}, days, { [day]: Object.assign({}, old, { [on]: Math.round(((old[on] ?? 0) + s) * 10) / 10 }) });
            if (write) save();
        }
        since = now;
        on = live ? app : "";
    }
    function save(): void {
        const keep = Object.keys(days).sort().slice(-35), out = {};
        for (const d of keep) out[d] = days[d];
        file.setText(JSON.stringify(out));
    }
    function clear(): void { days = ({}); save(); }
    function sum(day: string): real { return Object.values(days[day] ?? {}).reduce((a, b) => a + b, 0); }
    function words(s: real): string { const m = Math.round(s / 60); return m < 1 ? "Under 1 min" : m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : ""); }
    FileView { id: file; path: Quickshell.statePath("usage.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.days = JSON.parse(text()); } catch (e) {} } }
}
