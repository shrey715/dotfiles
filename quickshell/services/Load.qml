pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// What uses the computer. desk-ask works it out every two seconds, only while something shows it.
Singleton {
    id: root
    property bool shown: false       // the window
    property int watchers: 0         // and whatever else shows it
    readonly property bool live: shown || watchers > 0
    property var now: null           // { cpu, memory, room, swap, warm, fan, down, up, reads, writes }
    property var apps: []
    property var past: ({ cpu: [], memory: [], warm: [], down: [] })
    readonly property int keep: 36

    onLiveChanged: if (live) Hyprland.refreshToplevels(); else { now = null; apps = []; past = { cpu: [], memory: [], warm: [], down: [] }; }
    Process {
        running: root.live
        command: [Prefs.ask, "load"]
        stdout: SplitParser {
            onRead: line => {
                let next;
                try { next = JSON.parse(line); } catch (e) { return; }
                if (!root.live) return;
                const add = (list, v) => [...list, v].slice(-root.keep);
                root.past = { cpu: add(root.past.cpu, next.cpu / 100), memory: add(root.past.memory, next.memory / next.room), warm: add(root.past.warm, Math.max(0, (next.warm - 30) / 70)), down: add(root.past.down, next.down + next.up) };
                root.apps = next.apps.map(root.named);
                root.now = next;
            }
        }
    }
    // The app a group of processes is: by one of its windows, by the name systemd has for it, or by its own.
    function named(a: var): var {
        const window = Hyprland.toplevels.values.find(w => a.pids.includes(w.lastIpcObject?.pid));
        const entry = window ? Apps.entry(window.lastIpcObject.class) : a.unit ? Apps.entry(a.unit) : a.mine && a.memory > 2e7 ? DesktopEntries.byId(a.name) : null;
        return Object.assign(a, { title: entry?.name || a.name, picture: entry ? Apps.picture(entry.icon) : "" });
    }
    function size(bytes: real): string { return bytes >= 1e9 ? (bytes / 1e9).toFixed(1) + " GB" : bytes >= 1e6 ? Math.round(bytes / 1e6) + " MB" : Math.round(bytes / 1e3) + " kB"; }

    // Asked to close first. Whatever is still there after a while can be made to.
    property var asked: ({})         // key -> when
    function end(keys: var, name: string): void {
        const force = keys.some(k => stuck(k));
        Quickshell.execDetached([Prefs.ask, "end", ...(force ? ["force"] : []), ...keys]);
        const when = {};
        for (const k of keys) when[k] = Date.now();
        asked = Object.assign({}, asked, when);
    }
    function stuck(key: string): bool { return key in asked && Date.now() - asked[key] > 4000; }
}
