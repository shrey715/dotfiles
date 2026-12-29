pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Your own commands. They live in ~/.config/commands/commands.json. From that this writes commands.zsh, which
// every terminal reads, and ~/.config/hypr/commands.lua with their keys. The launcher shows them too.
Singleton {
    id: root
    property bool shown: false     // the window to edit them in
    property var list: []          // { name, about, run, ask, quiet, keys }
    property string problem: ""
    signal saved(name: string)

    readonly property string home: Quickshell.env("HOME")
    readonly property string folder: home + "/.config/commands/"

    function find(name: string): var { return list.find(c => c.name === name) ?? null; }

    // ---- running

    // In a terminal, which stays open, or quietly with the answer as a notification.
    function terminal(text: string): void {
        Launch.app(["env", "FROM_LAUNCHER=1", "kitty", "--directory", home, "zsh", "-ic", text + "\nexec zsh"], "kitty", "");
    }
    function run(name: string, words: string): void {
        const command = find(name);
        if (!command) return;
        const text = words.trim() ? name + " " + words.trim() : name;
        if (!command.quiet) return terminal(text);
        Quickshell.execDetached(["zsh", "-c", `
            source ~/.config/commands/commands.zsh
            export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
            said=$(eval "$1" 2>&1); code=$?
            if (( code )); then notify-send -a "$2" "Failed" "\${said:-Exit code $code}"; else notify-send -a "$2" "Done" "$said"; fi
        `, "command", text, name]);
    }

    // ---- saving

    function quoted(text: string): string { return "'" + text.replace(/'/g, "'\\''") + "'"; }
    function zsh(all: var): string {
        return "# Written by the Commands window (Super + X). Change them there, or this is overwritten.\\n".replace("\\n", "\n") + all.map(c => {
            const about = c.about ? "\n# " + c.about.replace(/\n/g, " ") : "";
            // Anything that uses what is typed after it, or has several lines, has to be a function.
            return /\n|\$[1-9@*#]|\$\{[1-9@*#]/.test(c.run)
                ? `${about}\nunalias -- ${quoted(c.name)} 2> /dev/null\nfunction ${c.name} {\n${c.run}\n}`
                : `${about}\nunset -f -- ${quoted(c.name)} 2> /dev/null\nalias -- ${quoted(c.name + "=" + c.run)}`;
        }).join("\n") + "\n";
    }
    function lua(all: var): string {
        return "-- Written by the Commands window (Super + X). Change them there, or this is overwritten.\n" + all.filter(c => c.keys).map(c =>
            `hl.bind(${JSON.stringify(c.keys)}, hl.dsp.exec_cmd(${JSON.stringify("qs ipc call commands run " + quoted(c.name))}), { description = ${JSON.stringify("Run " + c.name)} })`).join("\n") + "\n";
    }
    function wrong(command: var, old: string): string {
        if (!/^[\w.~+-]+$/.test(command.name)) return "Allowed: letters, numbers, . _ -";
        if (!command.run.trim()) return "Command is empty";
        if (command.name !== old && find(command.name)) return "Name already in use";
        const twin = command.keys && list.find(c => c.keys === command.keys && c.name !== old);
        return twin ? "Shortcut already used by " + twin.name : "";
    }
    // Everything is tried out first. Only what zsh can read is written.
    function save(command: var, old: string): void {
        problem = wrong(command, old);
        if (problem) return;
        const next = old && find(old) ? list.map(c => c.name === old ? command : c) : [...list, command];
        store(next, command.name);
    }
    function remove(name: string): void { const was = list; store(list.filter(c => c.name !== name), ""); Undo.offer(name + " deleted", () => store(was, ""), null); }
    function store(next: var, name: string): void {
        test.next = next;
        test.name = name;
        test.command = ["zsh", "-c", 'f=$(mktemp) && print -r -- "$1" > "$f" && zsh -n "$f" 2>&1 | sed "s|$f:[0-9]*: ||"; code=$pipestatus[1]; rm -f "$f"; exit $code', "test", zsh(next)];
        test.running = true;
    }
    Process {
        id: test
        property var next
        property string name
        property string said: ""
        stdout: StdioCollector { onStreamFinished: test.said = text.trim() }
        onExited: code => {
            if (code) { root.problem = "Syntax error: " + (test.said || "unclosed quote or bracket") ; return; }
            root.problem = "";
            const keys = root.lua(root.list) !== root.lua(next);
            root.list = next;
            file.setText(JSON.stringify(next, null, 2) + "\n");
            shell.setText(root.zsh(next));
            if (keys) { binds.setText(root.lua(next)); reload.restart(); }
            root.saved(name);
        }
    }
    Timer { id: reload; interval: 200; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    FileView {
        id: file
        path: root.folder + "commands.json"
        printErrors: false
        onLoaded: { try { root.list = JSON.parse(text()); shell.setText(root.zsh(root.list)); } catch (e) { root.problem = "Can't read commands.json: " + e.message; } }
    }
    FileView { id: shell; path: root.folder + "commands.zsh"; printErrors: false }
    FileView { id: binds; path: root.home + "/.config/hypr/commands.lua"; printErrors: false }
}
