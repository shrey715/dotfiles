pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs

Singleton {
    id: root
    readonly property UPowerDevice battery: UPower.displayDevice
    // The display device adds up all batteries, but doesn't know how worn they are.
    readonly property int health: Math.round(UPower.devices.values.find(d => d.isLaptopBattery && d.healthSupported)?.healthPercentage ?? 0)
    property real holds: 0           // Wh when full
    property real held: 0            // and when it was new
    property int cycles: 0
    function measure(): void { wear.running = true; }
    Process {
        id: wear
        running: true
        command: ["sh", "-c", 'b=$(upower -e | grep -m1 battery_BAT) || exit; for p in EnergyFull EnergyFullDesign ChargeCycles; do busctl --system get-property org.freedesktop.UPower "$b" org.freedesktop.UPower.Device $p; done']
        stdout: StdioCollector { onStreamFinished: { const [full, design, cycles] = text.trim().split("\n").map(l => Number(l.split(" ")[1])); root.holds = full || 0; root.held = design || 0; root.cycles = cycles || 0; } }
    }
    readonly property bool present: battery?.isLaptopBattery ?? false
    readonly property int percent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool plugged: !UPower.onBattery
    readonly property bool low: present && !plugged && percent <= Prefs.now.lowWarn
    readonly property real left: Math.max(0, (plugged ? battery?.timeToFull : battery?.timeToEmpty) ?? 0)

    readonly property string words: {
        const until = Prefs.clock(new Date(Date.now() + left * 1000));
        if (plugged) return percent >= 99 || !left ? "Plugged in" : "Full by " + until;
        return !left ? "On battery" : left > 86400 ? "More than 24 h left" : "Lasts until " + until;
    }

    onPluggedChanged: { Prefs.plugged = plugged; if (Ui.settled) Audio.play(plugged ? "power-plug" : "power-unplug", "soundPlug"); announce(); }
    Component.onCompleted: Prefs.plugged = plugged
    function say(text: string, more: var, time: int): void { if (Ui.settled && present) Ui.show(Object.assign({ kind: "gauge", icon: plugged ? Icons.bolt : Icons.leaf, text, value: percent / 100 }, more), time); }
    function announce(): void { say((plugged ? "Charging, " : "On battery, ") + percent + "%", {}, 2200); }
    // Charging stops early when a limit is set, so then that is full.
    readonly property bool full: present && plugged && (battery?.state === UPowerDeviceState.FullyCharged || percent >= 100)
    onFullChanged: if (full) say("Battery full", {}, 4000)
    onPercentChanged: if (!plugged && [Prefs.now.lowWarn, 10, 5].includes(percent)) {
        const saving = PowerProfiles.profile === PowerProfile.PowerSaver;
        say("Battery at " + percent + "%", { icon: Icons.bolt, alert: true, choice: saving ? "" : "Save power", run: () => PowerProfiles.profile = PowerProfile.PowerSaver }, percent > 10 ? 8000 : 15000);
    }
}
