pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The apps in the dock, in order. Dragging one saves the new order in ~/.local/state/quickshell.
Singleton {
    id: root
    property var apps: ["firefox", "zapfast", "google-chrome", "com.microsoft.VSCode", "kitty", "com.anthropic.Claude", "spotify", "termius-app", "files"]

    function store(next: var): void { apps = next; file.setText(JSON.stringify(next)); }
    function pin(id: string, at: int): void { const next = apps.filter(a => a !== id); next.splice(at < 0 ? next.length : at, 0, id); store(next); }
    function unpin(id: string): void { store(apps.filter(a => a !== id)); }
    function move(from: int, to: int): void {
        const next = [...apps];
        next.splice(to, 0, next.splice(from, 1)[0]);
        store(next);
    }
    FileView {
        id: file
        path: Quickshell.statePath("dock.json")
        printErrors: false
        onLoaded: { try { const saved = JSON.parse(text()); if (Array.isArray(saved)) root.apps = saved.map(a => a === "thunar" ? "files" : a); } catch (e) {} }
    }
}
