pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Warmer colors in the evening. hyprsunset follows the times in hyprsunset.conf, and this overrules it until then.
Singleton {
    id: root
    property bool on: false
    readonly property int warmth: Prefs.now.nightWarmth
    function toggle(): void {
        on = !on;
        Quickshell.execDetached(["hyprctl", "hyprsunset", ...(on ? ["temperature", String(warmth)] : ["identity"])]);
    }
    function preview(): void { soon.restart(); }
    Timer { id: soon; interval: 80; onTriggered: Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(root.warmth)]) }
    function refresh(): void { look.running = true; }
    Component.onCompleted: refresh()
    Process { id: look; command: ["hyprctl", "hyprsunset", "identity", "get"]; stdout: StdioCollector { onStreamFinished: root.on = text.trim() === "false" } }
}
