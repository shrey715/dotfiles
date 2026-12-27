pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Free space on every drive you can reach: once a minute while something shows it, and now and then to warn you.
Singleton {
    id: root
    property int watchers: 0
    property var list: []   // { name, size, free, used }

    function words(bytes: real): string {
        return bytes >= 1e12 ? (bytes / 1e12).toFixed(1) + " TB" : bytes >= 1e10 ? Math.round(bytes / 1e9) + " GB" : bytes >= 1e9 ? (bytes / 1e9).toFixed(1) + " GB" : Math.round(bytes / 1e6) + " MB";
    }
    function refresh(): void { df.running = true; }

    Timer { interval: root.watchers > 0 ? 60000 : 600000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: df
        command: ["df", "-B1", "--output=target,size,avail", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "-x", "squashfs"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [];
                for (const line of text.trim().split("\n").slice(1)) {
                    const m = /^(.*?)\s+(\d+)\s+(\d+)$/.exec(line);
                    if (!m || /^\/(boot|var|snap|sys|proc)/.test(m[1])) continue;
                    const size = Number(m[2]), free = Number(m[3]);
                    found.push({ name: m[1] === "/" ? "System" : m[1].split("/").pop(), size, free, used: size ? 1 - free / size : 0 });
                }
                const before = root.list[0]?.used ?? 0;
                root.list = found;
                if (Ui.settled && before < 0.95 && (found[0]?.used ?? 0) >= 0.95) Ui.show({ kind: "words", icon: Icons.disk, text: "Low disk space, " + root.words(found[0].free) + " left", alert: true }, 8000);
            }
        }
    }
}
