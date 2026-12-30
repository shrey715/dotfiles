pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs

// QML of your own: widgets in ~/.config/desktop/widgets and drawings on the wallpaper in ~/.config/desktop/overlays. A file is
// one of them, and what you save shows at once (parts/Written.qml). One with the name of a widget that comes with the shell,
// such as clock.qml, takes its place. In a comment at the top it can say `name: Countdown`, `icon: clock` and `sizes: 2x1, 1x1`.
Singleton {
    id: root
    readonly property string home: Prefs.home + "/.config/desktop"
    property var texts: ({})         // what is in each file, by its path
    readonly property var widgets: names("widgets")
    readonly property var overlays: names("overlays")
    function names(folder: string): var { const at = home + "/" + folder + "/"; return Object.keys(texts).filter(p => p.startsWith(at)).map(p => p.slice(at.length, -4)).sort((a, b) => a.localeCompare(b)); }
    function path(folder: string, name: string): string { return home + "/" + folder + "/" + name + ".qml"; }
    // A widget is "my/Name", unless it stands in for one of the shell's.
    function file(kind: string): string { return path("widgets", kind.replace(/^my\//, "")); }
    function text(kind: string): var { return texts[file(kind)]; }
    readonly property var kinds: {
        const out = {};
        for (const name of widgets) {
            if (name in Tiles.stock) continue;
            const say = key => new RegExp("^//\\s*" + key + ":\\s*(.+?)\\s*$", "m").exec(texts[path("widgets", name)] ?? "")?.[1] ?? "";
            const sizes = (say("sizes").match(/[1-9]\s*x\s*[1-9]/g) ?? []).map(m => m.split("x").map(Number));
            out["my/" + name] = { name: say("name") || name, icon: Icons[say("icon")] ?? Icons.pen, sizes: sizes.length ? sizes : [[2, 1], [1, 1]] };
        }
        return out;
    }

    function put(path: string, text: var): void { const next = Object.assign({}, texts); if (text === null) delete next[path]; else next[path] = text; texts = next; }
    component Folder: Instantiator {
        id: folder
        required property string name
        model: FolderListModel { folder: root.ready ? "file://" + encodeURI(root.home + "/" + folder.name) : ""; nameFilters: ["*.qml"]; showDirs: false }
        delegate: FileView {
            required property string filePath
            path: filePath
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: root.put(filePath, text())
            Component.onDestruction: root.put(filePath, null)
        }
    }
    // A folder that isn't there couldn't be watched.
    property bool ready: false
    Process { running: true; command: ["mkdir", "-p", root.home + "/widgets", root.home + "/overlays"]; onExited: root.ready = true }
    Folder { name: "widgets" }
    Folder { name: "overlays" }

    // ---- making and changing them

    function edit(path: string): void { Launch.file(path); }
    // A copy of the shell's own, to change
    function take(kind: string): void {
        const to = file(kind);
        if (text(kind) !== undefined) return edit(to);
        make.to = to;
        make.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && cp -n -- "$1" "$2"', "take", Quickshell.shellPath("desk/tiles/" + Tiles.source(kind)), to];
        make.running = true;
    }
    function start(folder: string, name: string): string {
        const as = name.trim().replace(/[\/\\"\n]/g, "").replace(/^\.+/, "").replace(/\.qml$/, "");
        if (!as || names(folder).some(n => n.toLowerCase() === as.toLowerCase()) || folder === "widgets" && as in Tiles.stock) return "";
        make.to = path(folder, as);
        make.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && [ ! -e "$2" ] && sed "s/NAME/$3/g" "$1" > "$2"', "start", Quickshell.shellPath(folder === "widgets" ? "desk/tiles/new.txt" : "desk/overlay.txt"), make.to, as.replace(/[&\/]/g, "\\$&")];
        make.running = true;
        return as;
    }
    Process { id: make; property string to; onExited: code => { if (!code) root.edit(to); } }
    // To the trash. The shell's own comes back.
    function drop(path: string): void {
        const was = texts[path], name = path.split("/").pop();
        put(path, null);
        Undo.offer(name + " deleted", () => root.put(path, was), () => Quickshell.execDetached(["gio", "trash", "--", path]));
    }

    // ---- if one takes the whole shell down

    // The names of those that are just being made are in a file. Still there when the shell starts, one of them ended it, and
    // they wait until you ask for them. An ordinary end takes the file away (systemd/quickshell.service).
    property var held: []
    property var trying: []
    function tries(path: string): void { if (trying.includes(path)) return calm.restart(); trying = [...trying, path]; mark.setText(JSON.stringify(trying)); calm.restart(); }
    function free(path: string): void { held = held.filter(p => p !== path); }
    Timer { id: calm; interval: 3000; onTriggered: { root.trying = []; mark.setText(""); } }
    FileView { id: mark; path: Quickshell.env("XDG_RUNTIME_DIR") + "/desk-trying.json"; printErrors: false; blockLoading: true; onLoaded: { if (root.trying.length || !text().trim()) return; try { root.held = JSON.parse(text()); } catch (e) {} } }
}
