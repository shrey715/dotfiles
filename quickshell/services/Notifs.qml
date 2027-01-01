pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import qs

Singleton {
    id: root
    // Do not disturb: when you ask for it, with or without an end, and every day from one time to another. Turning it off
    // during those hours lasts until they are over.
    readonly property bool quiet: asked || planned
    property bool asked: false
    property real until: 0           // 0 has no end
    property real skipped: 0
    readonly property bool planned: Prefs.now.quietPlan && span(clock.date).on && clock.date.getTime() >= skipped
    readonly property string said: asked ? until ? "Until " + Prefs.clock(new Date(until)) : "" : planned ? "Until " + Prefs.clock(span(clock.date).end) : ""
    SystemClock { id: clock; precision: SystemClock.Minutes; onDateChanged: root.watch() }
    function next(time: string, from: var): var { const [h, m] = time.split(":").map(Number), d = new Date(from); d.setHours(h, m, 0, 0); if (d <= from) d.setDate(d.getDate() + 1); return d; }
    function span(now: var): var { const end = next(Prefs.now.quietTo, now), start = next(Prefs.now.quietFrom, now); return { on: end < start, end }; }
    function hush(on: bool, end: real): void {
        if (!on && planned) skipped = span(new Date()).end.getTime();
        asked = on;
        until = on ? end : 0;
        kept.setText(JSON.stringify({ asked, until, skipped }));
    }
    // For so many minutes, or with -1 until the morning
    function pause(minutes: int): void { hush(true, minutes < 0 ? next(Prefs.now.quietMorning, new Date()).getTime() : minutes ? Date.now() + minutes * 60000 : 0); }
    function watch(): void { if (asked && until && Date.now() >= until) hush(false, 0); }
    function lasting(m: int): string { return m < 60 ? m + " min" : m % 60 ? Math.floor(m / 60) + " h " + m % 60 : m / 60 + " h"; }
    FileView { id: kept; path: Quickshell.statePath("quiet.json"); printErrors: false; blockLoading: true; onLoaded: { try { const k = JSON.parse(text()); root.asked = k.asked === true; root.until = k.until || 0; root.skipped = k.skipped || 0; root.watch(); } catch (e) {} } }
    property var replying: null     // the one an answer is typed for
    property var seen: []           // the apps that ever sent one
    FileView { id: known; path: Quickshell.statePath("notifiers.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.seen = JSON.parse(text()); } catch (e) {} } }
    property var gone: []           // cleared, but not for good yet
    readonly property var list: [...server.trackedNotifications.values].filter(n => !gone.includes(n)).reverse()

    // One after the other, from the top. The rest goes at once, because it can't be seen.
    function clear(): void {
        const all = [...list];
        if (!all.length) return;
        Undo.finish();
        gone = all.slice(5);
        sweep.left = all.slice(0, 5);
        sweep.start();
        Undo.offer(all.length === 1 ? "Notification cleared" : all.length + " notifications cleared", () => { sweep.stop(); root.gone = []; }, () => { sweep.stop(); for (const n of all) n?.dismiss(); root.gone = []; });
    }
    Timer { id: sweep; property var left: []; interval: 45; repeat: true; triggeredOnStart: true; onTriggered: if (left.length) { root.gone = [...root.gone, left[0]]; left = left.slice(1); } else stop() }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        inlineReplySupported: true
        onNotification: n => {
            n.tracked = true;
            // Keep the last fifty.
            const all = [...server.trackedNotifications.values];
            for (const old of all.slice(0, Math.max(0, all.length - 50))) old.dismiss();
            if (n.lastGeneration)
                return;
            const urgent = n.urgency === NotificationUrgency.Critical;
            if (n.appName && !root.seen.includes(n.appName)) { root.seen = [...root.seen, n.appName].sort((a, b) => a.localeCompare(b)); known.setText(JSON.stringify(root.seen)); }
            if (Prefs.now.noticeMuted.includes(n.appName) && !urgent) { n.dismiss(); return; }
            Past.add(n);
            Unread.came(n);
            const full = Prefs.now.noticeFull && (Hyprland.focusedWorkspace?.hasFullscreen ?? false);
            if (!root.quiet && !full || urgent || Prefs.now.noticeAlways.includes(n.appName)) {
                Glow.news(n, urgent);
                Audio.play(urgent ? "dialog-warning" : "message-new-instant", "soundNotice");
                Ui.show({ kind: "notification", it: n }, urgent ? 12000 : Prefs.now.noticeTime * 1000);
            }
        }
    }
}
