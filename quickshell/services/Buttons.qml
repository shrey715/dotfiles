pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import qs

// The lid and the power button. systemd handles them unless you chose something else in Settings: then this
// holds it back, and Hyprland passes them on (hypr/binds.lua). Without this shell it is systemd's again.
Singleton {
    id: root
    component Hold: Process { property string what; command: ["systemd-inhibit", "--what=" + what, "--who=Settings", "--why=Custom action", "--mode=block", "sleep", "infinity"] }
    Hold { what: "handle-lid-switch"; running: Prefs.now.lid !== "sleep" }
    Hold { what: "handle-power-key"; running: Prefs.now.powerKey !== "off" }

    function act(what: string): void {
        const run = { poweroff: ["systemctl", "poweroff"], lock: ["systemctl", "--user", "start", "lockscreen.service"] }[what];
        if (what === "sleep") Awake.sleep();
        else if (what === "screen") Hyprland.dispatch('hl.dsp.dpms({ action = "off" })');
        else if (run) Quickshell.execDetached(run);
        else if (what === "ask") Ui.leave(4, "");
    }
    function lid(closed: bool): void {
        if (Prefs.now.lid === "sleep" || Awake.on && Awake.lid) return;
        if (closed) act(Prefs.now.lid);
        else if (Prefs.now.lid === "screen") Hyprland.dispatch('hl.dsp.dpms({ action = "on" })');
    }
    function button(): void { if (Prefs.now.powerKey !== "off") act(Prefs.now.powerKey); }

    // ---- power mode by where the power comes from, and sleep before the battery is empty

    readonly property var modes: ({ saver: PowerProfile.PowerSaver, balanced: PowerProfile.Balanced, performance: PowerProfile.Performance })
    readonly property string wanted: Power.plugged ? Prefs.now.onPower : Prefs.now.onBattery
    onWantedChanged: if (modes[wanted] !== undefined && (wanted !== "performance" || PowerProfiles.hasPerformanceProfile)) PowerProfiles.profile = modes[wanted]
    readonly property bool empty: Prefs.now.lowDo !== "none" && Power.present && !Power.plugged && Power.percent <= Prefs.now.lowAt
    onEmptyChanged: if (empty && Ui.settled) { Ui.show({ kind: "words", icon: Icons.moon, text: "Battery at " + Power.percent + (Prefs.now.lowDo === "off" ? "%, powering off" : "%, going to sleep"), alert: true }, 20000); last.start(); }
    Timer { id: last; interval: 20000; onTriggered: if (root.empty) root.act(Prefs.now.lowDo === "off" ? "poweroff" : "sleep") }
    function start(): void {}
}
