pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The battery of a USB headset. Each maker has a way of its own to ask for it, and headsetcontrol knows most of them. It is
// only asked while a headset is plugged in, every five minutes. Without that program there is nothing here.
Singleton {
    id: root
    property bool able: false
    property bool found: false
    property string name: ""
    property int percent: 0
    property bool charging: false
    Process { running: true; command: ["sh", "-c", "command -v headsetcontrol"]; onExited: code => { root.able = code === 0; if (root.able) ask.running = true; } }
    Process {
        id: ask
        command: ["headsetcontrol", "-b", "-o", "json"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null;
                try { d = JSON.parse(text).devices.find(d => d.battery && d.battery.level >= 0); } catch (e) {}
                root.found = !!d;
                if (d) { root.name = d.product || d.device; root.percent = d.battery.level; root.charging = d.battery.status === "BATTERY_CHARGING"; }
            }
        }
    }
    Timer { interval: 300000; repeat: true; running: root.able; onTriggered: ask.running = true }
}
