pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The lights of keyboards, mice and the like in your accent color, through OpenRGB if it is there. It is only run when the
// color has changed.
Singleton {
    id: root
    function start(): void {}
    property bool able: false
    readonly property string hue: String(Prefs.now.tint).replace("#", "").toUpperCase()
    readonly property bool on: able && Prefs.now.rgb
    onHueChanged: if (on) soon.restart()
    onOnChanged: if (on) soon.restart()
    Timer { id: soon; interval: 800; onTriggered: put.running = true }
    Process { id: put; command: ["openrgb", "--mode", "static", "--color", root.hue] }
    Process { running: true; command: ["sh", "-c", "command -v openrgb"]; onExited: code => root.able = code === 0 }
}
