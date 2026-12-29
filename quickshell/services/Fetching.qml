pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Downloads of the browsers. They tell nobody how far they are, but a file that isn't whole has an ending of its own, and the
// shell knows where you save things (services/Files.qml). A file that stops growing doesn't count.
Singleton {
    id: root
    property var now: []             // { path, size, app, name }
    function of(entry: var): var { return now.filter(f => f.app === entry?.id); }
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
