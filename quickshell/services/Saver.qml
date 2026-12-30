pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs

// Draws less while the power saver is on: no blur and no shadows, the music bars slower, and covers that stand still.
Singleton {
    id: root
    function start(): void {}
    readonly property bool on: Prefs.now.saveEffects && PowerProfiles.profile === PowerProfile.PowerSaver
    // Game mode does more than this, and puts everything back when it ends.
    onOnChanged: if (!Game.on) { if (on) plain(); else Quickshell.execDetached(["hyprctl", "reload"]); }
    function plain(): void { Quickshell.execDetached(["hyprctl", "eval", 'hl.config({ ["decoration.blur.enabled"] = false, ["decoration.shadow.enabled"] = false })']); }
    // Whenever Hyprland reads its settings, they would be back.
    Connections { target: Hyprland; function onRawEvent(event: HyprlandEvent): void { if (event.name === "configreloaded" && root.on && !Game.on) root.plain(); } }
}
