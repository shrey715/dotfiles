pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs

// The laptop's screen, its keyboard light, and monitors that let a computer set theirs (DDC, through ddcutil).
Singleton {
    id: root
    readonly property string device: "/sys/class/backlight/intel_backlight/"
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/light"
    property real most: 0
    property real value: 0
    property bool ours: false

    function set(to: real): void {
        ours = true;
        value = Math.max(0.01, to);
        calm.restart();
        send.restart();
    }
    // From the keys: small steps when it is dark, larger ones when it is bright, the way eyes see it.
    function nudge(by: int): void {
        now.reload();
        const step = value < 0.1 || value <= 0.1 && by < 0 ? 0.02 : 0.05;
        set(Math.min(1, value + by * step));
        Ui.show({ kind: "level", icon: Icons.sun, value, dim: false }, 1400);
    }
    // One command per moment while a slider is dragged.
    Timer { id: send; interval: 40; onTriggered: Quickshell.execDetached([root.script, "screen", String(Math.round(root.value * 100))]) }
    Timer { id: calm; interval: 500; onTriggered: root.ours = false }

    FileView { id: full; path: root.device + "max_brightness"; blockLoading: true; onLoaded: { root.most = Number(text()); now.reload(); } }
    FileView {
        id: now
        path: root.device + "brightness"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (!root.most) return;
            const next = Number(text()) / root.most;
            if (root.ours) { calm.restart(); return; }
            if (Math.abs(next - root.value) < 0.002) return;
            root.value = next;
            if (Ui.settled) Ui.show({ kind: "level", icon: Icons.sun, value: next, dim: false }, 1400);
        }
    }

    // ---- the keyboard

    readonly property string board: "asus::kbd_backlight"
    property int keys: -1            // -1 when it has no light
    property int keysMost: 0
    function light(to: int): void { keys = to; Quickshell.execDetached([script, "keys", String(to)]); read.restart(); }
    // What the keyboard really did, not what was asked.
    Timer { id: read; interval: 400; onTriggered: lamp.reload() }
    function step(by: int): void {
        if (keys < 0) return;
        light(Math.max(0, Math.min(keysMost, keys + by)));
        Ui.show({ kind: "level", icon: Icons.keyboard, value: keysMost ? keys / keysMost : 0, dim: keys === 0 }, 1400);
    }
    FileView { id: top; path: "/sys/class/leds/" + root.board + "/max_brightness"; printErrors: false; blockLoading: true; onLoaded: root.keysMost = Number(text()) }
    FileView { id: lamp; path: "/sys/class/leds/" + root.board + "/brightness"; printErrors: false; blockLoading: true; onLoaded: root.keys = Number(text()) }

    // ---- monitors

    property var others: []          // { bus, name, value }
    function refresh(): void { lamp.reload(); if (Quickshell.screens.some(s => !s.name.startsWith("eDP"))) look.running = true; else others = []; }
    function setOther(bus: string, to: real): void {
        others = others.map(o => o.bus === bus ? Object.assign({}, o, { value: to }) : o);
        waiting = Object.assign({}, waiting, { [bus]: Math.round(to * 100) });
        if (!tell.running) tell.next();
    }
    property var waiting: ({})
    // A monitor needs a tenth of a second for each change, so only the last one counts.
    Process {
        id: tell
        function next(): void {
            const bus = Object.keys(root.waiting)[0];
            if (!bus) return;
            const to = root.waiting[bus], rest = Object.assign({}, root.waiting);
            delete rest[bus];
            root.waiting = rest;
            command = ["ddcutil", "--bus", bus, "--noverify", "setvcp", "10", String(to)];
            running = true;
        }
        onExited: next()
    }
    Process {
        id: look
        command: ["sh", "-c", `
            ddcutil detect --brief 2> /dev/null | awk '/I2C bus:/ { bus = $NF; sub(".*-", "", bus) } /DRM.connector:/ { on = $NF; sub("card[0-9]+-", "", on) } /Monitor:/ { sub(".*Monitor: *", ""); print bus "|" on "|" $0 }' | while IFS='|' read -r bus on name; do
                echo "$bus|$on|$(ddcutil --bus "$bus" getvcp 10 --brief 2> /dev/null)"
            done
        `]
        stdout: StdioCollector {
            onStreamFinished: root.others = text.split("\n").filter(Boolean).map(line => {
                const [bus, on, said] = line.split("|"), [, , , value, most] = (said ?? "").split(" ");
                return Number(most) ? { bus, name: Screens.list.find(s => s.name === on)?.title ?? on, value: Number(value) / Number(most) } : null;
            }).filter(Boolean)
        }
    }
    Component.onCompleted: { full.text(); now.text(); top.text(); lamp.text(); soon.start(); }
    Connections { target: Quickshell; function onScreensChanged(): void { soon.restart(); } }
    Timer { id: soon; interval: 3000; onTriggered: root.refresh() }
}
