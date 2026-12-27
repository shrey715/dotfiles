pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Which keyboard layout is on, when you have more than one.
Singleton {
    id: root
    property string now: ""
    readonly property bool several: Prefs.now.layouts.length > 1
    readonly property string tag: (Prefs.now.layouts.find(l => l.name === now)?.layout ?? Prefs.now.layouts[0]?.layout ?? "").toUpperCase()
    function next(): void { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); }
    Connections { target: Hyprland; function onRawEvent(event: HyprlandEvent): void { if (event.name !== "activelayout") return; const next = event.data.slice(event.data.indexOf(",") + 1); if (root.several && Ui.settled && root.now && next !== root.now) Ui.show({ kind: "words", icon: Icons.keyboard, text: next }, 1200); root.now = next; } }
    onSeveralChanged: if (several) look.running = true
    Process { id: look; running: root.several; command: ["hyprctl", "devices", "-j"]; stdout: StdioCollector { onStreamFinished: { try { root.now = JSON.parse(text).keyboards.find(k => k.main)?.active_keymap ?? ""; } catch (e) {} } } }
}
