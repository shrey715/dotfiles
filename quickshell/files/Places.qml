pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Where one can go: your own folders and bookmarks, drives, and other computers. Folders dragged here become bookmarks, and files
// dropped on a place go there.
Item {
    id: root
    property string place: ""
    property bool saving: false                 // nothing can be saved in "Recent" or the trash
    property bool full: false                   // for the file manager: the trash, other computers, and what can be done with a place
    signal chosen(path: string)
    signal another(path: string)                // in a new tab
    signal dropped(urls: var, path: string)
    signal menu(rows: var, x: real, y: real)
    property var folders: []
    property var marks: []
    property var drives: []                     // mounted some other way than by us
    property var hosts: []
    property var linked: []                     // the computers that are connected
    property string joining: ""
    readonly property var paths: [...folders, ...marks].map(p => p.path)
    readonly property string book: Quickshell.env("HOME") + "/.config/gtk-3.0/bookmarks"

    Process {
        id: read
        running: true
        // Your own folders, the bookmarks all file managers share, and drives
        command: ["sh", "-c", 'for d in DOWNLOAD DOCUMENTS PICTURES VIDEOS MUSIC DESKTOP; do p=$(xdg-user-dir $d); [ -d "$p" ] && [ "$p" != "$HOME" ] && printf "place\\t%s\\n" "$p"; done; sed -n "s/^file:\\/\\///p" "$1" 2>/dev/null | sed "s/^/mark\\t/"; findmnt -rno TARGET | grep -E "^/(media|run/media|mnt)/" | sed "s/^/drive\\t/"; [ -n "$2" ] || exit 0; ~/.local/bin/desk-net hosts | sed "s/^/host\\t/"; ~/.local/bin/desk-net list | sed "s/^/linked\\t/"', "places", root.book, root.full ? "1" : ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = { place: [], mark: [], drive: [], host: [], linked: [] };
                for (const l of text.split("\n").filter(Boolean)) {
                    const [kind, rest] = l.split("\t");
                    if (kind === "host" || kind === "linked") { all[kind].push(rest); continue; }
                    const [address, ...name] = rest.split(" "), path = kind === "mark" ? decodeURIComponent(address) : kind === "drive" ? rest.replace(/\\x([0-9a-f]{2})/g, (_, h) => String.fromCharCode(parseInt(h, 16))) : rest;
                    if (all.place.some(p => p.path === path) || all.mark.some(p => p.path === path) || path === Prefs.home) continue;
                    all[kind].push({ name: kind === "mark" && name.length ? name.join(" ") : path.split("/").pop() || "/", path, icon: kind === "drive" ? Icons.disk : ({ Pictures: Icons.picture, Music: Icons.note, Videos: Icons.film, Downloads: Icons.fetch, Documents: Icons.page })[path.split("/").pop()] ?? Icons.folder });
                }
                root.folders = all.place;
                root.marks = all.mark;
                root.drives = all.drive.filter(d => !Drives.list.some(x => x.parts.some(p => p.mount === d.path)));
                root.hosts = [...new Set(all.host)];
                root.linked = all.linked;
            }
        }
    }
    Connections { target: Drives; function onListChanged(): void { read.running = true; } }
    FileView { path: root.book; watchChanges: true; printErrors: false; onFileChanged: { reload(); read.running = true; } }
    // ---- bookmarks, in the file that GTK apps use too
    function write(all: var): void { Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1.new" && mv -f "$1.new" "$1"', "marks", book, all.map(m => Files.address(m.path) + (m.name !== m.path.split("/").pop() ? " " + m.name : "")).join("\n") + (all.length ? "\n" : "")]); marks = all; }
    function add(path: string): void { if (!paths.includes(path)) write([...marks, { name: path.split("/").pop(), path, icon: Icons.folder }]); }
    function drop(path: string): void { const was = marks; write(marks.filter(m => m.path !== path)); Undo.offer("Bookmark removed", () => root.write(was), null); }

    readonly property var rows: {
        const out = [...(saving ? [] : [{ name: "Recent", path: "recent", icon: Icons.again }]), { name: "Home", path: Prefs.home, icon: Icons.folder }, ...folders, ...marks.map(m => Object.assign({ mark: true }, m)), ...(full ? [{ name: "Trash", path: "trash", icon: Icons.bin }] : [])];
        const sticks = [].concat(...Drives.list.map(d => d.parts.map(p => ({ name: p.name, path: p.mount, icon: Icons.usb, drive: d, part: p, note: Drives.busy[d.disk] ? "Ejecting" : Drives.problem[d.disk] || (p.mount ? Disks.words(p.free) + " free" : p.locked ? "Encrypted" : "") }))));
        out.push({ head: "Drives" }, { name: "System", path: "/", icon: Icons.disk }, ...drives, ...sticks);
        if (full && hosts.length) out.push({ head: "Network" }, ...hosts.map(h => ({ name: h, path: Quickshell.env("XDG_RUNTIME_DIR") + "/desk-net/" + h, icon: Icons.globe, host: h, on: linked.includes(h), note: joining === h ? "Connecting" : "" })));
        return out;
    }
    function choose(it: var, tab: bool): void {
        const go = p => tab ? another(p) : chosen(p);
        if (it.part && !it.part.mount) return it.part.locked ? Drives.unlock(it.part) : Drives.mount(it.part, true);
        if (!it.host || it.on) return go(it.path);
        joining = it.host;
        join.tab = tab;
        join.command = [Prefs.home + "/.local/bin/desk-net", "open", it.host];
        join.running = true;
    }
    Process {
        id: join
        property bool tab: false
        stdout: StdioCollector { id: where }
        stderr: StdioCollector { id: why }
        onExited: code => { const host = root.joining; root.joining = ""; read.running = true; if (code) Ui.show({ kind: "words", icon: Icons.globe, text: host + ": " + (why.text.trim() || "can't be reached"), alert: true }, 5000); else { const p = where.text.trim(); if (tab) root.another(p); else root.chosen(p); } }
    }
    function choices(it: var): var {
        return [
            { icon: Icons.plus, text: "Open in new tab", run: () => root.choose(it, true) },
            it.mark && { icon: Icons.close, text: "Remove bookmark", run: () => root.drop(it.path) },
            it.path === "trash" && { icon: Icons.bin, text: "Empty trash", bad: true, run: () => Jobs.empty() },
            it.drive && { icon: Icons.eject, text: "Eject", run: () => Drives.eject(it.drive) },
            it.host && it.on && { icon: Icons.close, text: "Disconnect", run: () => { Quickshell.execDetached([Prefs.home + "/.local/bin/desk-net", "close", it.host]); later.restart(); } }
        ];
    }
    Timer { id: later; interval: 700; onTriggered: read.running = true }

    // How far copying is, in the file manager
    Column {
        id: work
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
        spacing: 12
        Repeater { model: ScriptModel { values: root.full ? Jobs.list.filter(j => j.grown).slice(0, 3) : [] } Progress { required property var modelData; job: modelData; small: true; width: work.width } }
    }
    // Its places are one stop for Tab, and the arrows go from one to the next.
    function walk(from: int, by: int): void { for (let i = from + by; rows[i]; i += by) if (!rows[i].head) return list.itemAtIndex(i)?.key.forceActiveFocus(Qt.TabFocusReason); }
    ListView {
        id: list
        Free { view: list }
        // The mark of the place you are at glides to the next one.
        Rectangle {
            parent: list.contentItem
            z: -1
            readonly property int at: root.rows.findIndex(r => !r.head && r.path === root.place)
            readonly property Item it: { list.count; list.contentHeight; return at >= 0 ? list.itemAtIndex(at) : null; }
            y: it?.y ?? 0
            width: list.width
            height: 34
            radius: Theme.row(13)
            color: Theme.raised
            opacity: it ? 1 : 0
            Glide on y { time: 0.26 }
            Fade on opacity {}
        }
        anchors { fill: parent; margins: 14; topMargin: 16; bottomMargin: work.height > 0 ? work.height + 28 : 14 }
        clip: true
        spacing: 2
        rebound: Settle {}
        model: ScriptModel { values: root.rows; objectProp: "path" }
        delegate: Rectangle {
            Press { id: key_; enabled: !one.head; focusPolicy: one.on || activeFocus ? Qt.TabFocus : Qt.NoFocus; walk: by => root.walk(one.index, by); text: one.it.name ?? ""; onClicked: root.choose(one.it, false) }
            id: one
            required property var modelData
            required property int index
            readonly property alias key: key_
            readonly property var it: root.rows.find(r => r.path === modelData.path && r.head === modelData.head) ?? modelData
            readonly property bool head: !!modelData.head
            readonly property bool on: !head && root.place === modelData.path
            width: ListView.view.width
            height: head ? 34 : 34
            radius: Theme.row(13)
            color: head || on ? "transparent" : spot.hovered || into.containsDrag ? Theme.raised : "transparent"
            border { width: into.containsDrag ? 1.5 : 0; color: Theme.second }
            Hover on color {}
            Label { visible: one.head; x: 12; anchors { bottom: parent.bottom; bottomMargin: 4 } text: one.modelData.head ?? ""; size: 12; color: Theme.soft }
            Icon { visible: !one.head; x: 12; anchors.verticalCenter: parent.verticalCenter; path: one.it.icon ?? ""; size: 17; lit: one.on; color: one.on ? Theme.ink : one.it.on ? Theme.second : Theme.soft }
            Label { id: called; visible: !one.head; x: 40; width: parent.width - 48 - (out.visible ? 28 : 0); y: note.visible ? 1 : (parent.height - height) / 2; text: one.it.name ?? ""; strong: one.on; color: Theme.ink }
            Label { id: note; visible: text !== ""; x: 40; y: 17; width: called.width; text: one.it.note ?? ""; size: 11; color: Theme.soft }
            Button { id: out; visible: !!one.it.drive && !!one.it.part?.mount; anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } size: 26; icon.name: Icons.eject; onClicked: Drives.eject(one.it.drive) }
            HoverHandler { id: spot; enabled: !one.head }
            TapHandler { enabled: !one.head && root.full; acceptedButtons: Qt.MiddleButton; onTapped: root.choose(one.it, true) }
            TapHandler { enabled: !one.head && root.full; acceptedButtons: Qt.RightButton; onTapped: point => { const p = one.mapToItem(null, point.position.x, point.position.y); root.menu(root.choices(one.it), p.x, p.y); } }
            DropArea { id: into; anchors.fill: parent; enabled: !one.head && root.full && one.modelData.path !== "recent" && !!one.modelData.path; keys: ["text/uri-list"]; onDropped: drop => { drop.accept(); root.dropped(drop.urls, one.modelData.path); } }
        }
        // A folder that lands below everything becomes a bookmark.
        footer: Item {
            width: ListView.view?.width ?? 0
            height: root.full ? 46 : 0
            visible: root.full
            Rectangle { anchors { fill: parent; topMargin: 6 } radius: Theme.row(13); color: "transparent"; border { width: 1.5; color: Theme.second } visible: keep.containsDrag; Label { anchors.centerIn: parent; text: "Add bookmark"; size: 12 } }
            DropArea { id: keep; anchors.fill: parent; keys: ["text/uri-list"]; onDropped: drop => { drop.accept(); for (const u of drop.urls) root.add(Files.plain(String(u)).replace(/\/$/, "")); } }
        }
    }
}
