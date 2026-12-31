pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// From a window to its app, and from an app to its icon.
Singleton {
    // The apps to choose from: without those that are parts of others, and those you hid
    readonly property var list: DesktopEntries.applications.values.filter(a => !a.noDisplay && !Prefs.now.appsHidden.includes(a.id) && !replaced.includes(a.id))
    // What the file manager of this shell took over from Thunar, while that is still installed
    readonly property var replaced: DesktopEntries.byId("files") ? ["thunar", "thunar-bulk-rename", "thunar-settings", "thunar-volman-settings"] : []
    function hide(entry: var): void { const was = Prefs.now.appsHidden; Prefs.set("appsHidden", [...was, entry.id]); Undo.offer(entry.name + " hidden", () => Prefs.set("appsHidden", was), null); }
    readonly property var names: ({ "code": "com.microsoft.VSCode", "chrome": "google-chrome", "dolphin": "org.kde.dolphin", "Claude": "com.anthropic.Claude", "Termius": "termius-app", "Discord Setup": "discord" })

    function entry(id: string): var {
        if (!id) return null;
        return DesktopEntries.byId(names[id] ?? id) ?? DesktopEntries.heuristicLookup(id);
    }
    // The windows of this shell all come from one program, with one id. Which app each is goes by its title.
    readonly property var ours: ({ "Settings": "desk-settings", "App store": "store", "Install app": "store", "System monitor": "desk-monitor", "Commands": "desk-commands" })
    function whose(id: string, title: string): var {
        if (id === "org.quickshell") return DesktopEntries.byId(/ - Files$/.test(title) ? "files" : ours[title] ?? "");
        // Discord's window for updates doesn't say which app it is of either.
        return entry(id || (title in names ? title : ""));
    }
    function owner(window: var): var { return whose(window.appId, window.title); }
    // The icon of a window, as Hyprland tells of it
    function face(window: var): string { const id = window?.lastIpcObject?.class ?? ""; return picture(whose(id, window?.title ?? "")?.icon || id); }
    function icon(id: string): string {
        return picture(entry(id)?.icon || id);
    }
    // In their own colors, or in one: those are files as well, made by icons/make.py, so they cost no more than the dots.
    readonly property string own: Prefs.home + "/.local/share/icons/Dots/"
    property var others: []          // which apps have them
    FileView { path: Prefs.now.iconStyle === "dots" ? "" : own + "others.json"; printErrors: false; blockLoading: true; onLoaded: { try { others = JSON.parse(text()); } catch (e) {} } }
    // Empty when there is no such icon.
    function picture(name: string): string {
        if (Prefs.now.iconStyle !== "dots" && others.includes(name)) return "file://" + own + Prefs.now.iconStyle + "/" + name + ".png";
        return !name ? "" : name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, true) || Quickshell.iconPath("application-x-executable", true);
    }
}
