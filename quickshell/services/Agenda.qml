pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// What is in your calendars: your own, and those you follow. bin/agenda reads them.
Singleton {
    id: root
    function start(): void {}
    readonly property string tool: Prefs.home + "/.local/bin/agenda"
    property var list: []            // { id, title, place, from, to, day, calendar }
    property var links: []           // { id, name, when, problem }
    property string first: ""        // the days that `list` is about
    property string last: ""
    property bool busy: false
    property string chosen: ""       // the day someone picked in the month
    readonly property var days: { const all = {}; for (const e of list) for (const d of covers(e)) (all[d] = all[d] ?? []).push(e); return all; }
    // The next few things from now on, today's first.
    function ahead(now: var, most: int): var { const t = now.getTime(); return list.filter(e => (e.day ? new Date(e.to || e.from).getTime() + 864e5 : new Date(e.to || e.from).getTime()) > t).sort((x, y) => x.from < y.from ? -1 : 1).slice(0, most); }
    function iso(d: var): string { return Qt.formatDate(d, "yyyy-MM-dd"); }
    // Every day it is on. One that ends at midnight isn't on the next.
    function covers(e: var): var {
        const out = [], end = new Date(e.to), at = new Date(e.from.slice(0, 10) + "T00:00");
        for (let i = 0; i < 62; i++) { if (i && at >= end) break; out.push(iso(at)); at.setDate(at.getDate() + 1); }
        return out;
    }

    // The month someone looks at, and always the next week, for the reminders.
    property var month: new Date()
    onMonthChanged: again.restart()
    Timer { id: again; interval: 60; onTriggered: root.refresh() }
    function refresh(): void {
        const now = new Date(), a = new Date(month.getFullYear(), month.getMonth(), -6), b = new Date(month.getFullYear(), month.getMonth() + 1, 7), week = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 7);
        first = iso(now < a ? now : a);
        last = iso(week > b ? week : b);
        look.running = false;
        look.command = [tool, "list", first, last];
        look.running = true;
    }
    Process { id: look; stdout: StdioCollector { onStreamFinished: { try { root.list = JSON.parse(text); } catch (e) {} root.arm(); } } }

    component Job: Process {
        id: job
        property string secret: ""
        property var then: null
        stdinEnabled: true
        onStarted: { if (secret) write(secret + "\n"); secret = ""; stdinEnabled = false; }
        stdout: StdioCollector { onStreamFinished: { let said = null; try { said = JSON.parse(text); } catch (e) {} if (job.then) job.then(said); } }
        onExited: destroy(500)
    }
    Component { id: jobs; Job {} }
    function work(words: var, secret: string, then: var): void { jobs.createObject(root, { command: [tool, ...words], secret, then, running: true }); }

    // "14:30 Dentist", "9 am - 10:15 Meeting", or only words for the whole day
    function add(day: string, text: string): void {
        const m = /^(\S+(?:\s*[ap]m)?)(?:\s*(?:-|to)\s*(\d\S*(?:\s*[ap]m)?))?\s+(.+)$/i.exec(text.trim()), a = m ? Clocks.clock(m[1]) : null, b = a && m[2] ? Clocks.clock(m[2]) : null;
        const what = a && (!m[2] || b) ? { title: m[3], day, from: a.time, to: b?.time ?? "" } : { title: text.trim(), day };
        if (what.title) work(["add"], JSON.stringify(what), () => refresh());
    }
    function drop(id: string): void { list = list.filter(e => e.id !== id); work(["drop", id], "", () => refresh()); }
    property string problem: ""
    function follow(name: string, address: string): void { busy = true; problem = ""; work(["link", name], address, said => { busy = false; if (Array.isArray(said)) { links = said; refresh(); } else problem = said?.problem ?? "Failed"; }); }
    function leave(id: string): void { work(["unlink", id], "", said => { if (Array.isArray(said)) links = said; refresh(); }); }
    function fetch(): void { if (!links.length || busy) return; busy = true; work(["fetch"], "", said => { busy = false; fetched = Date.now(); if (Array.isArray(said)) links = said; refresh(); }); }
    Component.onCompleted: { refresh(); work(["links"], "", said => { if (Array.isArray(said)) { links = said; fetch(); } }); }
    property double fetched: 0

    // ---- reminders
    property var told: ({})
    readonly property int early: Prefs.now.remind   // minutes, -1 for never
    function arm(): void { remind.interval = 1500; remind.restart(); }
    Timer {
        id: remind
        interval: 1500
        onTriggered: {
            const now = Date.now();
            let wait = 1800000;
            if (root.early >= 0) for (const e of root.list) {
                if (e.day) continue;
                const at = new Date(e.from).getTime(), key = e.from + e.title, from = at - root.early * 60000;
                if (from <= now && now < at + 60000 && !root.told[key]) {
                    root.told[key] = true;
                    Quickshell.execDetached(["notify-send", "-a", "Calendar", "--", e.title, Prefs.clock(new Date(at)) + (e.place ? "\n" + e.place : "")]);
                } else if (from > now) wait = Math.min(wait, from - now + 200);
            }
            if (root.links.length && now - root.fetched > 1800000) root.fetch();
            if (root.iso(new Date()) > root.first && root.iso(new Date(now + 5 * 86400000)) > root.last) root.refresh();
            // The clock jumps after sleep, so never far ahead when something is coming.
            interval = Math.max(500, Math.min(wait, wait < 1800000 ? 60000 : 1800000));
            restart();
        }
    }
}
