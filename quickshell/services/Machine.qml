pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Processor and memory use, from /proc, while something shows them. On battery it looks less often.
Singleton {
    id: root
    property int watchers: 0
    property real processor: 0
    property real memory: 0
    property var before: null

    Timer { interval: Power.plugged ? 2000 : Saver.on ? 8000 : 5000; repeat: true; running: root.watchers > 0; triggeredOnStart: true; onTriggered: { stat.reload(); info.reload(); } }
    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const n = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const total = n.slice(0, 8).reduce((a, b) => a + b, 0), idle = n[3] + (n[4] || 0);
            if (root.before && total > root.before.total) root.processor = Math.max(0, 1 - (idle - root.before.idle) / (total - root.before.total));
            root.before = { total, idle };
        }
    }
    FileView {
        id: info
        path: "/proc/meminfo"
        onLoaded: {
            const amount = name => Number(new RegExp(name + ":\\s+(\\d+)").exec(text())?.[1] ?? 0);
            if (amount("MemTotal")) root.memory = 1 - amount("MemAvailable") / amount("MemTotal");
        }
    }
}
