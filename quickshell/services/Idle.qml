pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// When to dim, lock and sleep: writes what hypr/hypridle.conf reads. hypridle only reads it when it starts.
Singleton {
    id: root
    function start(): void {}
    readonly property bool plugged: Power.plugged
    onPluggedChanged: if (Prefs.now.powerSplit) write()
    // A time of nothing is as good as never.
    function write(): void { const next = text(); if (next !== file.text()) { file.setText(next); again.restart(); } }
    function text(): string {
        const set = Prefs.now.powerSplit && plugged ? "ac" : "idle", s = k => { const m = Number(Prefs.now[set + k]); return m > 0 ? Math.round(m * 60) : 86400; };
        return "# Written by the Settings window, in seconds\n" + ["Dim", "Lock", "Off", "Sleep"].map(k => `$${k.toLowerCase()} = ${s(k)}`).join("\n")
            + `\n$keys = ${Prefs.now.idleKeys > 0 ? Math.round(Prefs.now.idleKeys * 60) : 86400}`
            + (Prefs.now.powerSplit ? "\n$nap = systemctl suspend" : "") + (Prefs.now.pauseMusic === true ? "" : "\n$before = loginctl lock-session") + "\n";
    }
    Timer { id: again; interval: 500; onTriggered: Quickshell.execDetached(["systemctl", "--user", "restart", "hypridle"]) }
    FileView { id: file; path: Prefs.home + "/.config/desktop/idle.conf"; printErrors: false }
}
