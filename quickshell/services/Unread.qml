pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland

// How many notifications an app sent since you were last in it. The dock shows it on the icon.
Singleton {
    id: root
    property var by: ({})            // the id of an app, and its notifications
    function of(entry: var): int { return by[entry?.id]?.length ?? 0; }
    function put(id: string, list: var): void { const next = Object.assign({}, by); if (list.length) next[id] = list; else delete next[id]; by = next; }
    function came(n: var): void {
        const entry = Apps.entry(n.desktopEntry) ?? Apps.entry(n.appName);
        // A player tells every song.
        if (!entry || n.transient || Tasks.player(entry) || here === entry.id) return;
        put(entry.id, [...(by[entry.id] ?? []), n]);
        n.closed.connect(() => root.put(entry.id, (root.by[entry.id] ?? []).filter(o => o !== n)));
    }
    readonly property string here: ToplevelManager.activeToplevel?.activated ? Apps.owner(ToplevelManager.activeToplevel)?.id ?? "" : ""
    onHereChanged: if (by[here]) put(here, [])
}
