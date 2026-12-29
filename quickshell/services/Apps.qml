pragma Singleton

import Quickshell

// From a window to its app, and from an app to its icon.
Singleton {
    readonly property var names: ({ "code": "com.microsoft.VSCode", "chrome": "google-chrome", "dolphin": "org.kde.dolphin", "Claude": "com.anthropic.Claude", "Termius": "termius-app", "Discord Setup": "discord" })

    function entry(id: string): var {
        if (!id) return null;
        return DesktopEntries.byId(names[id] ?? id) ?? DesktopEntries.heuristicLookup(id);
    }
    // Discord's window for updates doesn't say which app it is of, so that one goes by its title.
    function owner(window: var): var { return entry(window.appId || (window.title in names ? window.title : "")); }
    function icon(id: string): string {
        return picture(entry(id)?.icon || id);
    }
    // Empty when there is no such icon.
    function picture(name: string): string {
        return !name ? "" : name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, true) || Quickshell.iconPath("application-x-executable", true);
    }
}
