pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Keeps the screen on and the laptop from sleeping, until you turn it off or the time is up.
Singleton {
    id: root
    property bool on: false
    property bool lid: false          // also with the lid closed
    property double until: 0          // 0 for no end
    property var others: []           // apps that do the same: { who, why }
    readonly property string words: on && until ? "Until " + Prefs.clock(new Date(until)) : ""

    function start(minutes: int): void { until = minutes ? Date.now() + minutes * 60000 : 0; on = true; }
    function stop(): void { on = false; until = 0; }
    function toggle(): void { if (on) stop(); else start(0); }

    // hypridle and systemd both respect these, and they end with this process. Sleep in the menu still works.
    component Hold: Process {
        property string what
        command: ["systemd-inhibit", "--what=" + what, "--who=Keep awake", "--why=Requested by user", "--mode=block", "sleep", "infinity"]
    }
    Hold { what: "handle-lid-switch"; running: root.on && root.lid }
    Hold {
        what: "idle"
        running: root.on
        onExited: if (root.on) { root.on = false; Ui.show({ kind: "words", icon: Icons.eye, text: "Keep awake failed", alert: true }, 3000); }
    }
    Timer { interval: 10000; repeat: true; running: root.on && root.until > 0; onTriggered: if (Date.now() >= root.until) { root.stop(); Ui.show({ kind: "words", icon: Icons.moon, text: "Keep awake off" }, 3000); } }

    function refresh(): void { look.running = true; }
    Process {
        id: look
        command: ["systemd-inhibit", "--list", "--json=short"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.others = JSON.parse(text).filter(i => i.mode === "block" && /idle|sleep/.test(i.what) && i.who !== "Keep awake").map(i => ({ who: i.who, why: i.why }));
                } catch (e) { root.others = []; }
            }
        }
    }
}
