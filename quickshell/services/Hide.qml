pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// When the top bar and the dock are out of the way. Floating and tiled workspaces each have their own choice: never,
// bare (while the desktop is empty), room (while there are windows) or always.
Singleton {
    id: root
    // hypr/free.lua writes down which workspaces are floating.
    property var free: []
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/free-workspaces-" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.free = text().trim().split("\n").filter(Boolean).map(Number)
    }
    function floats(screen: var): bool { return free.includes(Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? 0); }
    function empty(screen: var): bool { return !Hyprland.monitorFor(screen)?.activeWorkspace?.toplevels.values.length; }
    function bar(screen: var): string { return floats(screen) ? Prefs.now.barAwayFree : Prefs.now.barAway; }
    function dock(screen: var): string { return floats(screen) ? Prefs.now.dockHideFree : Prefs.now.dockHide; }
    function now(way: string, screen: var): bool { return way === "always" || way === "bare" && empty(screen) || way === "room" && !empty(screen); }

    // On and off, for the kind of workspace you are on
    readonly property string kind: free.includes(Hyprland.focusedWorkspace?.id ?? 0) ? "barAwayFree" : "barAway"
    readonly property bool on: Prefs.now[kind] !== "never"
    function flip(): void { Prefs.set(kind, on ? "never" : "always"); }
}
