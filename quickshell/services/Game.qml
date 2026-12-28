pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs

// Everything for the game: no animations, blur or shadows, no notifications, full power, and the screen stays on.
// It ends with everything as it was before.
Singleton {
    id: root
    property bool on: false
    property bool alone: false       // it turned on by itself, so it goes off by itself
    property var before: null        // { profile, quiet }
    function start(): void {}
    function toggle(): void { alone = false; if (on) stop(); else go(); }

    // A game that fills the screen, by what its entry in the list of apps says, or by how Steam and Wine name them.
    readonly property string app: ToplevelManager.activeToplevel?.appId ?? ""
    readonly property bool playing: Prefs.now.gameAuto && (Hyprland.focusedWorkspace?.hasFullscreen ?? false) && (/^(steam_app_\d+|gamescope)$|\.exe$/i.test(app) || [...Apps.entry(app)?.categories ?? []].includes("Game"))
    onPlayingChanged: wait.restart()
    // Not for a moment in between, such as a dialog.
    Timer { id: wait; interval: 1500; onTriggered: if (root.playing && !root.on) { root.alone = true; root.go(); } else if (!root.playing && root.on && root.alone) root.stop() }

    function go(): void {
        before = { profile: PowerProfiles.profile, quiet: Notifs.asked, until: Notifs.until };
        on = true;
        if (PowerProfiles.hasPerformanceProfile) PowerProfiles.profile = PowerProfile.Performance;
        Notifs.hush(true, 0);
        kept.setText(JSON.stringify(before));
        plain();
        Ui.show({ kind: "words", icon: Icons.pad, text: "Game mode on" }, 1800);
    }
    function stop(): void {
        on = false;
        alone = false;
        back();
        Ui.show({ kind: "words", icon: Icons.pad, text: "Game mode off" }, 1800);
    }
    function back(): void {
        if (before) { PowerProfiles.profile = before.profile; Notifs.hush(before.quiet, before.until || 0); }
        before = null;
        kept.setText("");
        Quickshell.execDetached(["hyprctl", "reload"]);
    }
    function plain(): void { Quickshell.execDetached(["hyprctl", "eval", 'hl.config({ ["animations.enabled"] = false, ["decoration.blur.enabled"] = false, ["decoration.shadow.enabled"] = false, ["decoration.dim_inactive"] = false, ["render.direct_scanout"] = 1 })']); }
    // Changing a setting makes Hyprland read everything again, which would bring the animations back.
    Connections { target: Hyprland; function onRawEvent(event: HyprlandEvent): void { if (event.name === "configreloaded" && root.on) root.plain(); } }

    Process { running: root.on; command: ["systemd-inhibit", "--what=idle", "--who=Game mode", "--why=Game running", "--mode=block", "sleep", "infinity"] }
    Process { running: root.on; command: ["gamemoded", "-r"] }   // feral's gamemode, if it is there: the processor and the disk
    // If this shell ends in the middle of a game, the next one puts things back.
    FileView {
        id: kept
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/game-mode.json"
        printErrors: false
        blockLoading: true
        onLoaded: { if (root.on || !text().trim()) return; try { root.before = JSON.parse(text()); root.back(); } catch (e) {} }
    }
}
