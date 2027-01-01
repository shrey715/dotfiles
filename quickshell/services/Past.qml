pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs

// The notifications of the last 24 hours, also those that were cleared or came while it was quiet. Kept in ~/.local/state, which
// only you can read, and gone from there once they are older.
Singleton {
    id: root
    readonly property int day: 86400000
    property var list: []           // the newest first: { id, at, app, entry, icon, title, body, urgent }
    function plain(text: string): string { return (text ?? "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;|&#39;/g, "'").replace(/&amp;/g, "&").trim(); }
    // Only the name of an icon. A picture may be gone later, and an address would tell a stranger.
    function told(n: var, id: string, at: real): var { return { id, at, app: n.appName || "", entry: n.desktopEntry || "", icon: /^[\w.+-]+$/.test(n.appIcon) ? n.appIcon : "", title: plain(n.summary).slice(0, 200), body: plain(n.body).slice(0, 1000), urgent: n.urgency === NotificationUrgency.Critical }; }

    function add(n: var): void {
        // What an app asks not to keep, such as a volume or a one-time code
        if (!Prefs.now.noticePast || n.transient) return;
        const at = Date.now(), id = at + "-" + n.id;
        put([told(n, id, at), ...list]);
        // Many change what they say instead of sending another one.
        const again = () => { if (list.some(p => p.id === id)) put(list.map(p => p.id === id ? told(n, id, p.at) : p)); };
        n.summaryChanged.connect(again);
        n.bodyChanged.connect(again);
    }
    function put(next: var): void { const from = Date.now() - day; list = next.filter(p => p.at > from).slice(0, 500); save.restart(); }
    function drop(id: string): void { put(list.filter(p => p.id !== id)); }
    function clear(): void { const was = list; if (!was.length) return; put([]); Undo.offer("History cleared", () => root.put([...root.list, ...was]), null); }
    function entry(p: var): var { return Apps.entry(p.entry) ?? Apps.entry(p.app); }
    function picture(p: var): string { const e = entry(p); return e ? Apps.picture(e.icon) : p.icon ? Quickshell.iconPath(p.icon, true) : ""; }

    Timer { id: save; interval: 1500; onTriggered: file.setText(JSON.stringify(root.list)) }
    // So that old ones leave the disk as well
    Timer { interval: 600000; repeat: true; running: root.list.length > 0; onTriggered: if (root.list[root.list.length - 1].at <= Date.now() - root.day) root.put(root.list) }
    Connections { target: Prefs; function onNowChanged(): void { if (!Prefs.now.noticePast && root.list.length) root.put([]); } }
    FileView { id: file; path: Quickshell.statePath("notices.json"); printErrors: false; blockLoading: true; onLoaded: { try { const all = JSON.parse(text()); if (Array.isArray(all) && !root.list.length) root.list = all.filter(p => p?.at > Date.now() - root.day); } catch (e) {} } }
}
