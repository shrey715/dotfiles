pragma Singleton

import Quickshell

// Opens apps in a group of their own. Started plainly they would belong to this shell: they would share its limit
// on memory, which makes them crawl, and close whenever it starts again.
Singleton {
    id: root
    property int count: 0
    function app(command: var, name: string, folder: string): void {
        const unit = "app-" + (name || command[0].split("/").pop()).replace(/[^A-Za-z0-9_.]+/g, "_") + "-" + Date.now() + "_" + ++count;
        const run = { command: ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--slice=app.slice", "--unit=" + unit, "--", ...command] };
        if (folder) run.workingDirectory = folder;
        Quickshell.execDetached(run);
    }
    // From a .desktop file, or one of its actions
    function entry(entry: var, action: var): void {
        const command = [...(action ?? entry).command];
        if (command.length) app(entry.runInTerminal ? ["kitty", ...command] : command, entry.id, entry.workingDirectory);
    }
    // With the app for it (bin/open-file)
    function file(path: string): void { app([Quickshell.env("HOME") + "/.local/bin/open-file", path], path.split("/").pop(), ""); }
    // On a certain workspace. Hyprland starts it then, because only it can say where the window goes.
    function on(entry: var, space: int): void {
        const words = (entry.runInTerminal ? ["kitty", ...entry.command] : [...entry.command]).map(w => "'" + w.replace(/'/g, "'\\''") + "'").join(" ");
        Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.exec_cmd(${Compositor.q("systemd-run --user --scope --collect --quiet --slice=app.slice -- " + words)}, { workspace = "${Compositor.n(space)} silent" })`]);
    }
}
