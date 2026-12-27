pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Stops charging early, which wears the battery less. UPower does it, where the laptop can.
Singleton {
    id: root
    property bool can: false
    property bool on: false
    property int end: 80
    property string path: ""
    function toggle(): void { set.command = ["busctl", "--system", "call", "org.freedesktop.UPower", path, "org.freedesktop.UPower.Device", "EnableChargeThreshold", "b", on ? "false" : "true"]; set.running = true; }
    function refresh(): void { look.running = true; }
    Process { id: set; onExited: root.refresh() }
    Process {
        id: look
        running: true
        command: ["sh", "-c", `
            path=$(upower -e | grep -m1 battery_BAT) || exit
            echo "$path"
            for what in ChargeThresholdSupported ChargeThresholdEnabled ChargeEndThreshold; do busctl --system get-property org.freedesktop.UPower "$path" org.freedesktop.UPower.Device $what; done
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const [path, can, on, end] = text.trim().split("\n");
                root.path = path ?? "";
                root.can = can === "b true";
                root.on = on === "b true";
                root.end = Number(end?.split(" ")[1]) || 80;
            }
        }
    }
}
