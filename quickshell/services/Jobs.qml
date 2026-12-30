pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Everything that is done with files: bin/desk-fm.rs does it, each job in a program of its own that outlives this shell. Here is
// how far they are, what they ask, and the way back.
Singleton {
    id: root
    readonly property string tool: Prefs.home + "/.local/bin/"
    property var list: []            // the jobs under way: see Job
    property string undoes: ""       // what Undo would take back, and what Redo would do again
    property string redoes: ""
    signal changed                   // something is different on the disk
    signal made(paths: var)          // these are new, to choose them
    readonly property var asking: list.find(j => j.ask !== null) ?? null
    property var inside: null        // the window of the file manager that asks. Without one the question has its own.
    onAskingChanged: if (asking) inside = Files.front?.used ? Files.front : null

    component Job: Process {
        id: job
        property string kind
        property var files: []
        property string folder: ""
        property var at: null        // { bytes, files, allBytes, allFiles, now }
        property var ask: null       // { name, from, to, size, time, thereSize, thereTime, dir, same }
        property bool paused: false
        property bool flushing: false
        property real since: Date.now()
        property bool grown: false   // it takes long enough to be shown
        property bool quiet: false   // its window was closed
        property var then: null
        readonly property real part: !at ? 0 : at.allBytes > 0 ? at.bytes / at.allBytes : at.allFiles > 0 ? at.files / at.allFiles : 0
        property real rate: 0
        readonly property real left: rate > 0 && at ? (at.allBytes - at.bytes) / rate : 0
        readonly property string words: ({ copy: "Copying", move: "Moving", link: "Linking", trash: "Moving to trash", delete: "Deleting", empty: "Emptying trash", restore: "Restoring", undo: "Undoing", redo: "Redoing", convert: "Converting", extract: "Extracting", pack: "Compressing", admin: "Working" })[kind] ?? "Working"
        property var before: null
        function hear(line: string): void {
            let said;
            try { said = JSON.parse(line); } catch (e) { return; }
            if (said.at) {
                const now = Date.now();
                if (before && now - before.t > 700) { const r = (said.at.bytes - before.b) / (now - before.t) * 1000; rate = rate ? rate * 0.7 + r * 0.3 : r; before = { t: now, b: said.at.bytes }; } else if (!before) before = { t: now, b: said.at.bytes };
                at = said.at;
            } else if (said.ask) ask = said.ask;
            else if (said.flush) flushing = true;
            else if (said.end) result = said.end;
        }
        property var result: null
        function answer(way: string, all: bool): void { ask = null; write(way + (all ? " all" : "") + "\n"); }
        function pause(on: bool): void { paused = on; write((on ? "pause" : "resume") + "\n"); }
        function cancel(): void { if (["convert", "extract", "pack", "admin"].includes(kind)) return signal(15); ask = null; write("cancel\n"); }
        stdinEnabled: true
        stdout: SplitParser { onRead: line => job.hear(line) }
        stderr: StdioCollector { id: wrong }
        onExited: code => root.done(job, code, wrong.text)
    }
    Component { id: maker; Job {} }
    Timer { interval: 400; repeat: true; running: root.list.some(j => !j.grown); onTriggered: { for (const j of root.list) if (!j.grown && !j.ask && Date.now() - j.since > 900) { j.grown = true; root.list = [...root.list]; } } }

    // In a group of its own
    function apart(command: var): var { return ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--slice=app.slice", "--unit=files-" + Date.now() + "-" + Math.floor(Math.random() * 1e6), "--", ...command]; }
    function begin(kind: string, folder: string, files: var, then: var): var {
        const job = maker.createObject(root, { kind, folder, files, then, command: apart([tool + "desk-fm", kind, ...(folder ? [folder] : [])]) });
        list = [...list, job];
        job.running = true;
        if (files.length) job.write(files.join("\0") + "\0\0");
        return job;
    }
    function done(job: var, code: int, wrong: string): void {
        list = list.filter(j => j !== job);
        const end = job.result;
        if (end) {
            if (end.made.length) made(end.made);
            if (end.nothing) say(Icons.undo, job.kind === "undo" ? "Nothing to undo" : "Nothing to redo", false);
            else if (end.bad) complain(job, end);
            else if (["undo", "redo"].includes(job.kind)) say(Icons.undo, (job.kind === "undo" ? "Undone: " : "Done again: ") + end.label, false);
            else if (job.kind === "trash" && end.undo) Ui.show({ kind: "words", icon: Icons.bin, text: job.files.length === 1 ? nameOf(job.files[0]) + " moved to trash" : job.files.length + " items moved to trash", choice: "Undo", run: () => root.undo() }, 6000);
        } else if (code) say(Icons.folder, wrong.trim().split("\n").pop() || job.words + " didn't work", true);
        job.then?.(end, code);
        job.destroy();
        changed();
        last.running = true;
    }
    function say(icon: string, text: string, bad: bool): void { Ui.show({ kind: "words", icon, text, alert: bad }, bad ? 5000 : 2400); }
    function nameOf(path: string): string { return path.split("/").pop(); }
    // What went wrong, with a way out where there is one
    function complain(job: var, end: var): void {
        const f = end.failed[0], text = f.name + ": " + f.why + (end.bad > 1 ? " (and " + (end.bad - 1) + " more)" : ""), locked = end.failed.some(x => x.why === "No permission") && ["copy", "move", "trash", "rename", "mkdir", "touch"].includes(job.kind);
        const names = end.failed.map(x => x.name), rest = job.kind === "rename" ? job.files : job.files.filter(p => names.includes(nameOf(p)));
        Ui.show(Object.assign({ kind: "words", icon: locked ? Icons.lock : Icons.info, text, alert: true }, locked ? { choice: "As administrator", run: () => root.force(job.kind, job.folder, rest.length ? rest : job.files) } : {}), 9000);
    }

    // ---- what can be done

    function copy(files: var, folder: string): void { begin("copy", folder, files, null); }
    function move(files: var, folder: string): void { begin("move", folder, files, null); }
    function link(files: var, folder: string): void { begin("link", folder, files, null); }
    function trash(files: var): void { if (files.length) begin("trash", "", files, null); }
    function restore(files: var): void { begin("restore", "", files, null); }
    function rename(pairs: var): void { begin("rename", "", [].concat(...pairs), null); }
    function folder(path: string): void { begin("mkdir", path, [], null); }
    function file(path: string): void { begin("touch", path, [], null); }
    function undo(): void { begin("undo", "", [], null); }
    function redo(): void { begin("redo", "", [], null); }
    // These are for good, so they ask first (files/Sure.qml).
    property var sure: null          // { text, more, yes, run }
    function erase(files: var): void { if (files.length) sure = { text: files.length === 1 ? "Delete \"" + nameOf(files[0]) + "\" permanently?" : "Delete " + files.length + " items permanently?", more: "This can't be undone.", yes: "Delete", run: () => begin("delete", "", files, null) }; }
    function empty(): void { sure = { text: "Empty the trash?", more: "Everything in it is deleted permanently. This can't be undone.", yes: "Empty trash", run: () => begin("empty", "", [], null) }; }

    // Another program does it and says what it made, each with 0 at the end
    component Other: Job { stdinEnabled: false; stdout: StdioCollector { id: out } readonly property string said: out.text }
    Component { id: helper; Other {} }
    function hire(kind: string, command: var, then: var): void {
        const job = helper.createObject(root, { kind, command: apart(command), then: (end, code) => { const all = job.said.split("\0").filter(Boolean); if (all.length) root.made(all); then?.(all, code); } });
        list = [...list, job];
        job.running = true;
    }
    function convert(files: var, to: string): void { hire("convert", [tool + "desk-convert", to, ...files], (all, code) => { if (code) say(Icons.picture, all.length ? "Some couldn't be converted" : "Can't be converted", true); }); }
    function extract(files: var): void { hire("extract", [tool + "desk-unpack", ...files], null); }
    // Out of an archive that is shown as a folder
    function take(archive: string, inner: var, folder: string, then: var): void { hire("extract", [tool + "desk-archive", "get", archive, folder, ...inner], (all, code) => { if (all.length && !then) Quickshell.execDetached([tool + "desk-fm", "made", "Extract " + nameOf(all[0]), ...all]); if (!all.length) say(Icons.box, "Can't be extracted", true); then?.(all); }); }
    function pack(files: var, to: string): void { hire("pack", [tool + "desk-archive", "make", to, ...files], (all, code) => { if (all.length) Quickshell.execDetached([tool + "desk-fm", "made", "Compress " + nameOf(all[0]), ...all]); else say(Icons.box, "Can't be compressed", true); }); }
    // With the password of an administrator, for this one job. Only programs of the system run then, never one of ours, and nothing
    // that is there is replaced.
    function force(kind: string, folder: string, files: var): void {
        const run = ({ copy: ["cp", "-a", "--update=none-fail", "-t", folder, "--", ...files], move: ["mv", "--update=none-fail", "-t", folder, "--", ...files], mkdir: ["mkdir", "--", folder], touch: ["install", "-m", "644", "--no-target-directory", "/dev/null", folder], rename: ["mv", "--update=none-fail", "-T", "--", files[0], files[1]] })[kind];
        if (kind === "trash") return void (sure = { text: files.length === 1 ? "Delete \"" + nameOf(files[0]) + "\" as administrator?" : "Delete " + files.length + " items as administrator?", more: "Files of the system don't go to the trash. This can't be undone.", yes: "Delete", run: () => admin(["rm", "-r", "--one-file-system", "--preserve-root=all", "--", ...files]) });
        if (run) admin(run);
    }
    function admin(command: var): void { hire("admin", ["pkexec", "/usr/bin/" + command[0], ...command.slice(1)], (all, code) => { if (code && code !== 126) say(Icons.lock, "It didn't work", true); }); }

    // ---- copy, cut and paste, also from and to other programs

    property var held: null          // { files, cut }
    readonly property var cutting: held?.cut ? new Set(held.files) : new Set()
    function hold(files: var, cut: bool): void {
        if (!files.length) return;
        held = { files, cut };
        put.running = false;
        put.command = ["sh", "-c", 'printf "%s\\r\\n" "$@" | wl-copy --type text/uri-list', "hold", ...files.map(Files.address)];
        put.running = true;
    }
    Process { id: put }
    // What is on the clipboard now. Only when it is still ours does "cut" count.
    signal pasted
    function paste(folder: string): void { pasted(); get.to = folder; get.running = true; }
    Process {
        id: get
        property string to
        command: ["sh", "-c", 't=$(wl-paste --list-types 2>/dev/null); case "$t" in *x-special/gnome-copied-files*) echo gnome; wl-paste -t x-special/gnome-copied-files;; *text/uri-list*) echo uris; wl-paste -t text/uri-list;; *image/png*) f="$1/Pasted picture.png"; n=2; while [ -e "$f" ]; do f="$1/Pasted picture ($n).png"; n=$((n+1)); done; wl-paste -t image/png > "$f" && echo made && echo "$f";; *text/plain*) f="$1/Pasted text.txt"; n=2; while [ -e "$f" ]; do f="$1/Pasted text ($n).txt"; n=$((n+1)); done; wl-paste -n -t text/plain > "$f" && echo made && echo "$f";; *) echo nothing;; esac', "paste", to]
        stdout: StdioCollector {
            onStreamFinished: {
                const [kind, ...lines] = text.split(/\r?\n/).filter(Boolean), cut = kind === "gnome" && lines[0] === "cut", files = lines.filter(l => l.startsWith("file://")).map(Files.plain);
                if (kind === "made") { Quickshell.execDetached([root.tool + "desk-fm", "made", "Paste", lines[0]]); root.changed(); root.made([lines[0]]); return; }
                if (!files.length) return root.say(Icons.clip, "Nothing to paste", false);
                const ours = root.held && files.length === root.held.files.length && files.every((f, i) => f === root.held.files[i]);
                if (cut || ours && root.held.cut) { root.move(files, get.to); root.held = null; Quickshell.execDetached(["wl-copy", "--clear"]); } else root.copy(files, get.to);
            }
        }
    }

    Process { id: last; command: [root.tool + "desk-fm", "last"]; stdout: StdioCollector { onStreamFinished: { try { const s = JSON.parse(text); root.undoes = s.undo; root.redoes = s.redo; } catch (e) {} } } }
    Component.onCompleted: last.running = true
}
