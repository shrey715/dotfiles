pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Downloads of the browsers. They tell nobody how far they are, but a file that isn't whole has an ending of its own, and the
// shell knows where you save things (services/Files.qml). A file that stops growing doesn't count.
// Mister Download Manager does tell: it writes its list down when something starts or ends, and is asked every second until then.
Singleton {
    id: root
    property var now: []             // { path, size, app, name }
    property var told: []            // the same with { total, speed }
    readonly property string teller: "misterdownloadmanager"
    function of(entry: var): var { return entry?.id === teller ? told : now.filter(f => f.app === entry?.id); }
    // How much of all of them is there, from 0 to 1, and -1 when nobody knows
    function part(files: var): real { const all = files.reduce((a, f) => a + (f.total || NaN), 0); return all > 0 ? files.reduce((a, f) => a + f.size, 0) / all : -1; }
    FileView { path: (Quickshell.env("XDG_DATA_HOME") || Prefs.home + "/.local/share") + "/misterdownloadmanager/downloads.json"; watchChanges: true; preload: false; printErrors: false; onFileChanged: { reload(); status.running = true; } }
    Timer { interval: 1000; repeat: true; running: root.told.length > 0; onTriggered: status.running = true }
    Process {
        id: status
        running: true
        command: ["timeout", "3", "misterdownloadmanager-cli", "status", "-s", "downloading"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try { list = JSON.parse(text).downloads ?? []; } catch (e) {}
                const next = list.filter(d => /^downloading$/i.test(d.status)).map(d => ({ id: d.id, path: d.path, size: d.downloaded ?? 0, total: d.size ?? 0, speed: d.speed ?? 0, app: root.teller, name: d.file }));
                if (root.told.length && !next.length) root.finished(root.teller, root.told[0].path);
                root.told = next;
            }
        }
    }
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
    Process { id: end; stdout: StdioCollector { onStreamFinished: { const [app, path] = text.split("\n"); if (path) root.finished(app, path); } } }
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
