pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import qs

Singleton {
    id: root
    property bool quiet: false
    property var replying: null     // the one an answer is typed for
    property var seen: []           // the apps that ever sent one
    FileView { id: known; path: Quickshell.statePath("notifiers.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.seen = JSON.parse(text()); } catch (e) {} } }
    readonly property var list: [...server.trackedNotifications.values].reverse()

    // One after the other, from the top. The rest goes at once, because it can't be seen.
    function clear(): void {
        for (const n of list.slice(5)) n.dismiss();
        sweep.start();
    }
    Timer { id: sweep; interval: 55; repeat: true; triggeredOnStart: true; onTriggered: if (root.list.length) root.list[0].dismiss(); else stop() }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        inlineReplySupported: true
        onNotification: n => {
            n.tracked = true;
            // Keep the last fifty.
            const all = [...server.trackedNotifications.values];
            for (const old of all.slice(0, Math.max(0, all.length - 50))) old.dismiss();
            if (n.lastGeneration)
                return;
            const urgent = n.urgency === NotificationUrgency.Critical;
            if (n.appName && !root.seen.includes(n.appName)) { root.seen = [...root.seen, n.appName].sort((a, b) => a.localeCompare(b)); known.setText(JSON.stringify(root.seen)); }
            if (Prefs.now.noticeMuted.includes(n.appName) && !urgent) { n.dismiss(); return; }
            const full = Prefs.now.noticeFull && (Hyprland.focusedWorkspace?.hasFullscreen ?? false);
            if (!root.quiet && !full || urgent) {
                Audio.play(urgent ? "dialog-warning" : "message-new-instant", "soundNotice");
                Ui.show({ kind: "notification", it: n }, urgent ? 12000 : Prefs.now.noticeTime * 1000);
            }
        }
    }
}
