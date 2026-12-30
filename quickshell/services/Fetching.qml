pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Downloads of the browsers. With Plasma Integration they tell how far they are, to bin/desk-jobs. Without it only the files
// show it: one that isn't whole has an ending of its own, and the shell knows where you save things (services/Files.qml). A
// file that stops growing doesn't count.
Singleton {
    id: root
    property var now: []             // from the files: { path, size, app, name }
    property var told: []            // from the browser: the same with { id, total, speed, paused, can, note }
    property var heard: ({})         // when each app last told something
    function of(entry: var): var { const mine = told.filter(f => f.app === entry?.id); return mine.length ? mine : now.filter(f => f.app === entry?.id && !tells(f.app)); }
    function tells(app: string): bool { return Date.now() - (heard[app] ?? 0) < 8000; }
    // How much of all of them is there, from 0 to 1, and -1 when nobody knows
    function part(files: var): real { const all = files.reduce((a, f) => a + (f.total || NaN), 0); return all > 0 ? Math.min(1, files.reduce((a, f) => a + f.size, 0) / all) : -1; }
    // pause, resume or cancel
    function tell(what: string, file: var): void { jobs.write(what + " " + file.id + "\n"); }
    Process {
        id: jobs
        running: true
        command: [Prefs.home + "/.local/bin/desk-jobs"]   // bin/desk-jobs.rs
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                const said = JSON.parse(line);
                for (const f of [...root.told, ...(said.jobs ?? []), ...(said.end ? [said.end] : [])]) root.heard[f.app] = Date.now();
                if (said.show) return Files.asked(said.show, said.files);
                if (said.jobs) root.told = said.jobs.map(f => Object.assign(f, { name: f.path.split("/").pop() }));
                if (said.end && !said.end.code) root.finished(said.end.app, said.end.path);
            }
        }
        onExited: { root.told = []; again.restart(); }
    }
    Timer { id: again; interval: 5000; onTriggered: jobs.running = true }
    signal finished(app: string, path: string)

    readonly property var places: [...new Set([Prefs.home + "/Downloads", Files.kept.save, Files.kept.open].filter(Boolean))]
    property var found: []
    function look(): void { const all = []; for (let i = 0; i < folders.count; i++) { const m = folders.objectAt(i); for (let j = 0; j < m.count; j++) all.push(m.get(j, "filePath")); } found = all; }
    Instantiator {
        id: folders
        model: root.places
        FolderListModel { required property string modelData; folder: "file://" + encodeURI(modelData).replace(/#/g, "%23").replace(/\?/g, "%3F"); nameFilters: ["*.crdownload", "*.part"]; showDirs: false; onCountChanged: root.look(); onStatusChanged: root.look() }
    }
    property var seen: ({})          // how large each was, and since when
    onFoundChanged: {
        for (const f of now.filter(f => !found.includes(f.path))) { end.command = ["sh", "-c", '[ -s "$1" ] && printf "%s\\n%s" "$2" "$1"', "end", f.path.replace(/\.(crdownload|part)$/, ""), f.app]; end.running = true; }
        now = now.filter(f => found.includes(f.path));
        if (found.length) { idle.again = 0; stat.running = true; }
    }
    Process { id: end; stdout: StdioCollector { onStreamFinished: { const [app, path] = text.split("\n"); if (path && !root.tells(app)) root.finished(app, path); } } }
    Timer { id: idle; property int again: 0; interval: 1500; repeat: true; running: root.found.length > 0 && again < 20; onTriggered: stat.running = true }
    Process {
        id: stat
        command: ["stat", "-c", "%s\t%n", "--", ...root.found]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {}, going = [];
                for (const l of text.split("\n").filter(Boolean)) {
                    const at = l.indexOf("\t"), size = Number(l.slice(0, at)), path = l.slice(at + 1), old = root.seen[path];
                    next[path] = { size, since: old?.size === size ? old.since : Date.now(), grew: old ? old.grew || size > old.size : false };
                    if (next[path].grew && Date.now() - next[path].since < 15000) going.push({ path, size, app: path.endsWith(".part") ? "firefox" : "google-chrome", name: path.split("/").pop().replace(/\.(crdownload|part)$/, "") });
                }
                root.seen = next;
                root.now = going;
                idle.again = going.length ? 0 : idle.again + 1;
            }
        }
    }
}
