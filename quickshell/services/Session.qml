pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Leaving, and coming back to the apps that were open.
Singleton {
    id: root
    function start(): void {}
    property bool leaving: false
    property real left: 0            // when that was. The bar is closed with the apps, and starts again if you cancel.
    function leave(how: string): void {
        left = Date.now();
        if (Prefs.now.restoreApps && !leaving) write();
        leaving = true;
        // Hyprland starts it, because the bar itself is closed on the way.
        if (["logout", "reboot", "poweroff"].includes(how)) Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.exec_cmd("~/.config/hypr/scripts/leave ${how}")`]);
        calm.start();
    }
    // Something may have stopped it, such as an app that asks to save.
    Timer { id: calm; interval: 30000; onTriggered: root.leaving = false }

    // What is open is written down a while after it changes. While everything closes at the end, nothing is.
    readonly property string session: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? ""
    property string seen: Hyprland.toplevels.values.map(w => (w.wayland?.appId ?? "") + "@" + (w.workspace?.id ?? 0)).join()
    onSeenChanged: if (keep) note.restart()
    readonly property bool keep: Prefs.now.restoreApps
    onKeepChanged: if (keep) note.restart()
    Timer { id: note; interval: 12000; onTriggered: if (!root.leaving && Date.now() - root.left > 60000) root.write() }
    function write(): void {
        const apps = [];
        for (const t of Hyprland.toplevels.values) {
            const entry = Apps.entry(t.wayland?.appId ?? ""), space = t.workspace?.id ?? 0;
            // An app opens its own windows again, so once is enough.
            if (entry && !entry.noDisplay && !apps.some(a => a.id === entry.id)) apps.push({ id: entry.id, space: space > 0 ? space : 0 });
        }
        file.setText(JSON.stringify({ session, apps, left }) + "\n");
    }
    FileView { id: file; path: Quickshell.statePath("session.json"); printErrors: false; blockLoading: true; blockWrites: true }
    // Once in a session, a moment after it began, when the apps are known.
    Timer {
        running: true
        interval: 3500
        onTriggered: {
            let last;
            try { last = JSON.parse(file.text()); } catch (e) { last = null; }
            if (!Prefs.now.restoreApps) return;
            if (last?.session === root.session) root.left = Number(last.left) || 0;
            if (last && last.session !== root.session && Array.isArray(last.apps)) {
                for (const a of last.apps.slice(0, 20)) {
                    const entry = DesktopEntries.byId(String(a.id));
                    if (!entry || ToplevelManager.toplevels.values.some(w => Apps.entry(w.appId) === entry)) continue;
                    if (a.space > 0) Launch.on(entry, a.space); else Launch.entry(entry, null);
                }
            }
            note.restart();
        }
    }
}
