pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Folders that open with a password. gocryptfs keeps them encrypted in ~/.local/share/vaults, and shows an open
// one in ~/Vaults. Without the password nobody can read them, and that includes you.
Singleton {
    id: root
    property var list: []            // { name, open }
    property var busy: ({})
    property var problem: ({})
    readonly property string kept: Prefs.home + "/.local/share/vaults"
    readonly property string shown: Prefs.home + "/Vaults"
    function note(what: string, name: string, value: var): void { root[what] = Object.assign({}, root[what], { [name]: value }); }
    function fine(name: string): bool { return /^[^\x00-\x1f\/\\.-][^\x00-\x1f\/\\]{0,60}$/.test(name); }

    function refresh(): void { look.running = true; }
    Component.onCompleted: refresh()
    Process {
        id: look
        command: ["sh", "-c", 'for f in "$1"/*/gocryptfs.conf; do [ -e "$f" ] || continue; n=$(basename "$(dirname "$f")"); mountpoint -q "$2/$n" && echo "open $n" || echo "shut $n"; done', "look", root.kept, root.shown]
        stdout: StdioCollector { onStreamFinished: root.list = text.split("\n").filter(Boolean).map(l => ({ name: l.slice(5), open: l.startsWith("open") })) }
    }

    component Job: Process {
        id: job
        property string name
        property string secret: ""
        property string said: ""
        property var then: null
        stdinEnabled: true
        // Through a pipe, so no other program can read it from the list of processes.
        onStarted: { if (secret) write(secret + "\n"); secret = ""; stdinEnabled = false; }
        stdout: StdioCollector { onStreamFinished: job.said += text }
        stderr: StdioCollector { onStreamFinished: job.said += text }
        onExited: code => { root.note("busy", name, false); if (then) then(code, said); root.refresh(); destroy(500); }
    }
    Component { id: jobs; Job {} }
    function work(name: string, script: string, more: var, secret: string, then: var): void {
        note("problem", name, "");
        note("busy", name, true);
        jobs.createObject(root, { name, secret, then, command: ["sh", "-c", script, "vault", kept + "/" + name, shown + "/" + name, ...more], running: true });
    }
    // What gocryptfs says when it makes one has the master key in it, so it goes nowhere.
    function make(name: string, password: string): void {
        if (!fine(name) || list.some(v => v.name === name)) return;
        work(name, 'umask 077; [ ! -e "$1" ] && mkdir -p "$1" "$2" && gocryptfs -init -q -- "$1" > /dev/null 2>&1', [], password, code => { if (code) note("problem", name, "Creation failed"); else open(name, password); });
    }
    // In a group of its own, so that it stays open when this shell starts again.
    function open(name: string, password: string): void {
        const idle = Number(Prefs.now.vaultIdle) || 0;
        work(name, 'umask 077; mkdir -p "$2"; shift 2; exec systemd-run --user --scope --quiet --collect --slice=app.slice -- gocryptfs -q "$@"', [...(idle ? ["-idle", idle + "m"] : []), "--", kept + "/" + name, shown + "/" + name], password,
            (code, said) => { if (code) note("problem", name, code === 12 ? "Incorrect password" : said.trim().split("\n").pop().slice(0, 90) || "Unlock failed"); else Launch.app(["thunar", shown + "/" + name], "", ""); });
    }
    function shut(name: string): void {
        work(name, 'fusermount3 -u -- "$2" 2> /dev/null && rmdir -- "$2" && exit 0; fuser -m "$2" 2> /dev/null | tr -s " " "\\n" | grep . | sort -u | head -3 | xargs -r ps -o comm= -p | sort -u | paste -sd, ; exit 1', [], "",
            (code, said) => { if (code) note("problem", name, "In use" + (said.trim() ? " by " + said.trim().replace(/,/g, ", ") : "")); });
    }
}
