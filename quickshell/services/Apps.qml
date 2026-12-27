pragma Singleton

import Quickshell

// From a window to its app, and from an app to its icon.
Singleton {
    readonly property var names: ({ "code": "com.microsoft.VSCode", "dolphin": "org.kde.dolphin", "Claude": "com.anthropic.Claude", "Termius": "termius-app" })

    function entry(id: string): var {
        if (!id) return null;
        return DesktopEntries.byId(names[id] ?? id) ?? DesktopEntries.heuristicLookup(id);
    }
    function icon(id: string): string {
        return picture(entry(id)?.icon || id);
    }
    // Empty when there is no such icon.
    function picture(name: string): string {
        return !name ? "" : name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, true) || Quickshell.iconPath("application-x-executable", true);
    }
}
