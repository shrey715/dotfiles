pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.UPower
import qs

// How full each battery was over the last two weeks, and what the computer did in the last hour. A battery is written down
// when its level changes, so that costs nothing in between. The processor, memory and heat are read every 15 seconds, on
// battery every 30, which is three small files each time.
Singleton {
    id: root
    function start(): void {}

    // ---- batteries: by id { name, kind, log: [[time in minutes, percent, charging]] }

    property var devices: ({})
    readonly property int span: 14 * 24 * 60
    // Every one there is now: the laptop's, and those of headphones, mice and the like
    readonly property var here: {
        const out = [];
        if (Power.present) out.push({ id: "laptop", name: "Laptop", kind: "laptop", percent: Power.percent, charging: Power.plugged });
        for (const d of Bluetooth.devices.values) if (d.connected && d.batteryAvailable) out.push({ id: d.address, name: d.name, kind: d.icon, percent: Math.round(d.battery * 100), charging: false });
        for (const d of UPower.devices.values) if (!d.isLaptopBattery && d.type !== UPowerDeviceType.LinePower && d.type !== UPowerDeviceType.Battery && d.percentage > 0 && !out.some(o => o.name === d.model)) out.push({ id: d.nativePath, name: d.model || "Device", kind: "usb", percent: Math.round(d.percentage * 100), charging: d.state === UPowerDeviceState.Charging });
        if (Headset.found) out.push({ id: "headset", name: Headset.name, kind: "audio-headset", percent: Headset.percent, charging: Headset.charging });
        return out;
    }
    onHereChanged: note()
    function note(): void {
        const now = Math.floor(Date.now() / 60000);
        let next = null;
        for (const d of here) {
            const old = (next ?? devices)[d.id], log = old?.log ?? [], last = log[log.length - 1];
            if (last && last[1] === d.percent && last[2] === d.charging && now - last[0] < 180) continue;
            next = Object.assign({}, next ?? devices, { [d.id]: { name: d.name, kind: d.kind, log: [...log.filter(l => l[0] > now - span), [now, d.percent, d.charging]] } });
        }
        if (next) { devices = next; save.restart(); }
    }
    Timer { id: save; interval: 60000; onTriggered: file.setText(JSON.stringify(root.devices)) }
    FileView { id: file; path: Quickshell.statePath("batteries.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.devices = JSON.parse(text()); } catch (e) {} } }
    // Its level at the end of each of `n` parts of the last `hours`, from 0 to 1, and 0 while nothing is known
    function levels(id: string, hours: int, n: int): var {
        const log = devices[id]?.log ?? [], now = Date.now() / 60000, out = [];
        let i = 0, at = 0;
        for (let k = 1; k <= n; k++) {
            const end = now - hours * 60 * (1 - k / n);
            while (i < log.length && log[i][0] <= end) at = log[i++][1];
            out.push(at / 100);
        }
        return out;
    }
    function charged(id: string): string {
        const log = devices[id]?.log ?? [];
        for (let i = log.length - 1; i > 0; i--) if (!log[i][2] && log[i - 1][2]) return "Last charged " + when(log[i][0]);
        return "";
    }
    function when(minutes: int): string { const d = new Date(minutes * 60000), days = Math.floor((new Date().setHours(24, 0, 0, 0) - d) / 864e5); return (days === 0 ? "today" : days === 1 ? "yesterday" : Qt.formatDate(d, "ddd d MMM")) + " at " + Prefs.clock(d); }

    // ---- the last hour: { cpu, memory, warm }, each 240 numbers at most

    property var cpu: []
    property var memory: []
    property var warm: []
    property string sensor: ""
    readonly property int every: Power.plugged ? 15 : 30
    readonly property int keep: 240
    property var before: null
    Process { running: true; command: ["sh", "-c", 'for h in /sys/class/hwmon/*; do case $(cat "$h/name") in coretemp|k10temp|zenpower) echo "$h/temp1_input"; exit;; esac; done']; stdout: StdioCollector { onStreamFinished: root.sensor = text.trim() } }
    Timer { interval: root.every * 1000; repeat: true; triggeredOnStart: true; running: !Saver.on; onTriggered: { stat.reload(); info.reload(); if (root.sensor) heat.reload(); } }
    function add(list: var, v: real): var { return [...list, v].slice(-3600 / every); }
    FileView {
        id: stat; path: "/proc/stat"
        onLoaded: {
            const n = text().slice(0, 200).split("\n")[0].trim().split(/\s+/).slice(1).map(Number), total = n.slice(0, 8).reduce((a, b) => a + b, 0), idle = n[3] + (n[4] || 0);
            if (root.before && total > root.before.total) root.cpu = root.add(root.cpu, Math.max(0, 1 - (idle - root.before.idle) / (total - root.before.total)));
            root.before = { total, idle };
        }
    }
    FileView { id: info; path: "/proc/meminfo"; onLoaded: { const t = text(), of = name => Number(new RegExp(name + ":\\s+(\\d+)").exec(t)?.[1] ?? 0); if (of("MemTotal")) root.memory = root.add(root.memory, 1 - of("MemAvailable") / of("MemTotal")); } }
    FileView { id: heat; path: root.sensor; printErrors: false; onLoaded: root.warm = root.add(root.warm, Number(text()) / 1000) }
    // As `n` columns, each the highest of its part
    function columns(list: var, n: int): var {
        const each = 3600 / every / n, gone = n - Math.ceil(list.length / each), out = [];
        for (let i = 0; i < n; i++) { const part = i < gone ? [] : list.slice(Math.max(0, Math.round(list.length - (n - i) * each)), Math.round(list.length - (n - i - 1) * each)); out.push(part.length ? Math.max(...part) : 0); }
        return out;
    }
    function mean(list: var): real { return list.length ? list.reduce((a, b) => a + b, 0) / list.length : 0; }
}
