pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs
import qs.parts
import qs.services

// The file manager. Each tab has one folder, or two side by side. What it does with files is in services/Jobs.qml, and its parts
// are the ones of the window to open and save files (files/Window.qml).
FloatingWindow {
    id: root
    required property int modelData             // of Files.windows
    title: (tab ? tab.folderOf(tab.side).title(tab.folderOf(tab.side).place) : "") + " - Files"
    visible: true
    implicitWidth: 1180
    implicitHeight: 740
    minimumSize: Qt.size(720, 460)
    color: Theme.ground
    onClosed: { remember(); Files.gone(modelData); }
    Component.onDestruction: if (Files.front === root) Files.front = null
    Component.onCompleted: {
        Files.front = root;
        Files.lookThumbs();
        const asked = Files.windows.find(w => w.id === modelData), old = asked.folder ? [] : Files.kept.tabs ?? [];
        if (old.length) { for (const t of old) add(t[0], t[1] ?? "", false); at = 0; }
        else add(asked.folder || Prefs.home, "", true);
        if (asked.reveal.length) tab.pane.wanted = asked.reveal;
        Qt.callLater(() => pane?.focusHere());
    }
    // For another program that wants to see the details of a file
    Connections { target: root.pane; enabled: Files.facts > 0; function onPointed(): void { if (Files.front !== root || !root.pane.count) return; if (Date.now() - Files.facts < 4000) props.open(root.pane.chosen); Files.facts = 0; } }
    readonly property bool used: tab?.pane?.Window.active ?? false
    onUsedChanged: if (used) Files.front = root
    // From another program: a tab for it, or the one that is there already
    function come(folder: string, reveal: var): void {
        const was = title, i = tabs.findIndex(t => t.folderOf(0).place === folder);
        if (i >= 0) at = i; else add(folder, "", true);
        if (reveal.length) { tab.pane.wanted = reveal; tab.pane.reveal(reveal); }
        // The compositor hears of the new title later.
        const mine = ToplevelManager.toplevels.values.find(w => w.title === was);
        if (mine) Tasks.show(mine);
    }
    function remember(): void { Files.keep({ tabs: tabs.map(t => [t.folderOf(0).place, t.split ? t.folderOf(1).place : ""]).filter(t => t[0].startsWith("/") || t[0] === "recent") }); }

    // ---- tabs

    property var tabs: []
    property int at: 0
    property var before: null                   // the tab that was in front
    onTabChanged: { if (tab && tabs.includes(before)) tab.enter(); before = tab; }
    readonly property var tab: tabs[at] ?? null
    readonly property var pane: tab?.pane ?? null
    readonly property var folder: tab ? tab.folderOf(tab.side) : null
    property var closed: []
    function add(place: string, second: string, go: bool): void { const t = tabMaker.createObject(stage, { root }); t.start(place, second); tabs = [...tabs, t]; if (go) at = tabs.length - 1; }
    function shut(i: int): void {
        const t = tabs[i];
        if (tabs.length === 1) { remember(); Files.gone(modelData); return; }
        closed = [...closed.slice(-9), [t.folderOf(0).place, t.split ? t.folderOf(1).place : ""]];
        const now = at;
        tabs = tabs.filter(x => x !== t);
        at = Math.max(0, Math.min(tabs.length - 1, i < now ? now - 1 : now));
        t.destroy();
        Qt.callLater(() => pane?.focusHere());
    }
    function reopen(): void { if (!closed.length) return; const t = closed[closed.length - 1]; closed = closed.slice(0, -1); add(t[0], t[1], true); }
    Component { id: tabMaker; Tab { anchors.fill: parent; visible: root.tab === this; onVisibleChanged: if (visible) Qt.callLater(() => pane?.focusHere()) } }

    property alias placesView: side
    property alias menu_: menu
    property alias batch_: batch
    property alias box_: box
    property point pointer: Qt.point(300, 200)

    // ---- what a double click does

    function enter(row: var): void {
        const f = folder;
        if (row.dir) { if (f.place === "trash") return; return f.go(row.path); }
        const end = f.end(row);
        if (f.arc) return pane.ready(files => { if (files[0]) Launch.file(files[0]); });
        if (f.place === "trash") return;
        if (Files.packed(end) && end !== "iso" && end !== "jar") return f.go("arc:" + row.path + "|");
        Launch.file(row.path);
    }

    // ---- menus

    readonly property var paths: pane ? pane.chosen.map(f => f.path) : []
    function terminal(path: string): void { Launch.app(["kitty", "--directory", path], "kitty", ""); }
    property var apps: []                       // that open what is chosen
    Process { id: openers; property var then; stdout: StdioCollector { onStreamFinished: { try { root.apps = JSON.parse(text)[0]?.apps ?? []; } catch (e) { root.apps = []; } openers.then?.(); } } }
    function openWith(x: real, y: real): void {
        const row = pane.chosen[0], end = folder.end(row), files = paths;
        openers.command = [Prefs.ask, "defaults", "." + (end || "txt")];
        openers.then = () => menu.show([...apps.map((a, i) => ({ icon: Icons.window, text: a.name + (i ? "" : ", default"), run: () => { const e = DesktopEntries.byId(a.id.replace(/\.desktop$/, "")); Launch.app(["gtk-launch", a.id, ...files], a.id, ""); } })), "line", { icon: Icons.cog, text: "Default apps", run: () => Prefs.visit("Default apps") }], x, y);
        openers.running = true;
    }
    function choices(row: var, x: real, y: real): void {
        const f = folder, p = pane, files = paths, n = files.length, one = n === 1 ? p.chosen[0] : null, end = one ? f.end(one) : "", kinds = new Set(p.chosen.map(r => Files.pictures.includes(f.end(r)) && f.end(r) !== "svg" ? "picture" : /^(mp4|mkv|webm|mov|avi|m4v)$/.test(f.end(r)) ? "video" : /^(mp3|flac|ogg|wav|m4a|opus)$/.test(f.end(r)) ? "music" : "other"));
        const kind = kinds.size === 1 ? [...kinds][0] : "other", other = tab.split ? tab.other() : null, sub = rows => Qt.callLater(menu.show, rows, x, y);
        if (f.place === "trash") return menu.show(row ? [{ icon: Icons.undo, text: "Restore", run: () => Jobs.restore(files) }, { icon: Icons.bin, text: "Delete permanently", key: "Del", bad: true, run: () => Jobs.erase(files) }] : [{ icon: Icons.bin, text: "Empty trash", bad: true, run: () => Jobs.empty() }], x, y);
        if (f.arc) return menu.show(row ? [
            { icon: Icons.window, text: "Open", run: () => root.enter(one ?? row) },
            { icon: Icons.clip, text: "Copy", key: "Ctrl C", run: () => p.copy(false) },
            { icon: Icons.fetch, text: "Extract next to the archive", run: () => Jobs.take(f.arc.file, p.chosen.map(r => r.inner), f.arc.file.replace(/\/[^\/]*$/, "") || "/", null) },
            other?.real && { icon: Icons.send, text: "Extract to the other side", run: () => Jobs.take(f.arc.file, p.chosen.map(r => r.inner), other.place, null) }
        ] : [{ icon: Icons.box, text: "Extract everything", run: () => Jobs.extract([f.arc.file]) }], x, y);
        if (!row) return menu.show([
            f.real && { icon: Icons.folder, text: "New folder", key: "F10", run: () => p.create("folder") },
            f.real && { icon: Icons.page, text: "New file", run: () => p.create("file") },
            f.real && { icon: Icons.clip, text: "Paste", key: "Ctrl V", run: () => Jobs.paste(f.place) },
            { icon: Icons.undo, text: Jobs.undoes ? "Undo: " + Jobs.undoes : "Undo", key: "Ctrl Z", run: () => Jobs.undo() },
            Jobs.redoes && { icon: Icons.again, text: "Redo: " + Jobs.redoes, run: () => Jobs.redo() },
            "line",
            { icon: Icons.sliders, text: "Sort and group", run: () => sub(sorting()) },
            f.real && { icon: Icons.prompt, text: "Open terminal here", key: "F4", run: () => root.terminal(f.place) },
            f.real && { icon: Icons.pin, text: "Add bookmark", run: () => side.add(f.place) },
            f.real && { icon: Icons.info, text: "Properties", key: "Alt Enter", run: () => props.open([{ path: f.place, name: f.title(f.place), dir: true, size: 0, time: 0 }]) }
        ], x, y);
        const to = ({ picture: [["JPG", "jpg"], ["PNG", "png"], ["WebP", "webp"], ["AVIF", "avif"]], video: [["MP4", "mp4"], ["WebM", "webm"], ["GIF", "gif"], ["Only the sound (MP3)", "mp3"]], music: [["MP3", "mp3"], ["FLAC", "flac"], ["OGG", "ogg"], ["WAV", "wav"]] })[kind];
        menu.show([
            { icon: Icons.window, text: "Open", run: () => { if (one) root.enter(one); else for (const r of p.chosen.slice(0, 20)) if (r.dir) root.add(r.path, "", false); else Launch.file(r.path); } },
            one && !one.dir && { icon: Icons.grid, text: "Open with", run: () => root.openWith(x, y) },
            one?.dir && { icon: Icons.plus, text: "Open in new tab", run: () => root.add(one.path, "", false) },
            one?.dir && { icon: Icons.tiled, text: "Open on the other side", run: () => { if (!tab.split) tab.two(); tab.side = 1; tab.folderOf(1).go(one.path); } },
            "line",
            { icon: Icons.clip, text: "Copy", key: "Ctrl C", run: () => p.copy(false) },
            { icon: Icons.minus, text: "Cut", key: "Ctrl X", run: () => p.copy(true) },
            one?.dir && Jobs.held && { icon: Icons.fetch, text: "Paste into folder", run: () => Jobs.paste(one.path) },
            { icon: Icons.plus, text: "Duplicate", key: "Ctrl D", run: () => Jobs.copy(files, f.place) },
            other?.real && { icon: Icons.send, text: "Copy to the other side", key: "F5", run: () => Jobs.copy(files, other.place) },
            other?.real && { icon: Icons.next, text: "Move to the other side", key: "F6", run: () => Jobs.move(files, other.place) },
            { icon: Icons.pen, text: "Rename", key: "F2", run: () => p.rename() },
            { icon: Icons.bin, text: "Move to trash", key: "Del", bad: true, run: () => Jobs.trash(files) },
            "line",
            n > 0 && p.chosen.every(r => Files.packed(f.end(r))) && { icon: Icons.box, text: "Extract here", run: () => Jobs.extract(files) },
            { icon: Icons.box, text: "Compress", run: () => sub([[".zip", "ZIP, for everybody"], [".7z", "7z, small"], [".tar.gz", "tar.gz"], [".tar.zst", "tar.zst, fast"]].map(([e, t]) => ({ icon: Icons.box, text: t, run: () => root.pack(files, e) }))) },
            to && { icon: Icons.again, text: "Convert", run: () => sub([...to.filter(t => t[1] !== end).map(t => ({ icon: Icons.again, text: t[0], run: () => Jobs.convert(files, t[1]) })), "line", { icon: Icons.down, text: kind === "picture" ? "Shrink to 1920 pixels" : kind === "video" ? "Shrink to 720p" : "Shrink to 128 kbit", run: () => Jobs.convert(files, "small") }]) },
            { icon: Icons.more, text: "More", run: () => sub([
                { icon: Icons.clip, text: "Copy path", run: () => { Quickshell.execDetached(["wl-copy", "--", files.join("\n")]); Jobs.say(Icons.clip, "Path copied", false); } },
                one && { icon: Icons.eye, text: "Quick look", key: "Space", run: () => p.look(one) },
                { icon: Icons.phone, text: "Send to phone", run: () => Phones.give(files.map(Files.address).join(" ")) },
                { icon: Icons.fetch, text: "Put on the shelf", run: () => Shelf.add(files.map(Files.address)) },
                one && kind === "picture" && { icon: Icons.picture, text: "Use as wallpaper", run: () => Paper.hang(one.path, false) },
                one?.dir && { icon: Icons.pin, text: "Add bookmark", run: () => side.add(one.path) },
                { icon: Icons.prompt, text: "Open terminal here", run: () => root.terminal(one?.dir ? one.path : f.place) },
                one && !one.dir && { icon: Icons.lock, text: "Edit as administrator", run: () => Launch.app(["kitty", "--title", "Edit as administrator", "sudoedit", "--", one.path], "kitty", "") },
                { icon: Icons.lock, text: "Delete as administrator", bad: true, run: () => Jobs.force("trash", "", files) }
            ]) },
            { icon: Icons.info, text: "Properties", key: "Alt Enter", run: () => props.open(p.chosen) }
        ], x, y);
    }
    function pack(files: var, end: string): void {
        const at = folder.place === "/" ? "/" : folder.place + "/", name = files.length === 1 ? Jobs.nameOf(files[0]).replace(/(.)\.[^.]+$/, "$1") : folder.title(folder.place);
        const taken = new Set(folder.here.map(f => f.name)); let to = name + end, i = 2; while (taken.has(to)) to = name + " (" + i++ + ")" + end;
        Jobs.pack(files, at + to);
    }
    function sorting(): var {
        const k = Files.kept, by = (id, text) => ({ icon: Icons.sliders, text, on: k.by === id, run: () => Files.keep({ by: id, down: false }) });
        return [by("name", "By name"), by("time", "By date"), by("size", "By size"), by("kind", "By kind"), "line", { icon: Icons.again, text: "Reverse order", on: k.down, run: () => Files.keep({ down: !k.down }) }, { icon: Icons.list, text: "Group headings", on: k.grouped, run: () => Files.keep({ grouped: !k.grouped }) }, { icon: Icons.eye, text: "Hidden files", key: "Ctrl H", on: k.hidden, run: () => Files.keep({ hidden: !k.hidden }) }, { icon: Icons.disk, text: "Real folder sizes", on: k.sizes, run: () => Files.keep({ sizes: !k.sizes }) }];
    }

    // ---- keys of the window

    function key(event: var): bool {
        const ctrl = event.modifiers & Qt.ControlModifier, shift = event.modifiers & Qt.ShiftModifier, k = event.key, other = tab.split ? tab.other() : null;
        if (ctrl && k === Qt.Key_T) shift ? reopen() : add(folder.place, "", true);
        else if (ctrl && k === Qt.Key_W) shut(at);
        else if (ctrl && k === Qt.Key_N && !shift) Files.another(folder.place);
        else if (ctrl && (k === Qt.Key_Tab || k === Qt.Key_PageDown)) at = (at + 1) % tabs.length;
        else if (ctrl && (k === Qt.Key_Backtab || k === Qt.Key_PageUp)) at = (at + tabs.length - 1) % tabs.length;
        else if (event.modifiers & Qt.AltModifier && k >= Qt.Key_1 && k <= Qt.Key_9) { if (tabs[k - Qt.Key_1]) at = k - Qt.Key_1; }
        else if (k === Qt.Key_F3) tab.two();
        else if (k === Qt.Key_F4) { if (folder.real) terminal(folder.place); }
        else if (other?.real && folder.real && paths.length && k === Qt.Key_F5) Jobs.copy(paths, other.place);
        else if (other?.real && folder.real && paths.length && k === Qt.Key_F6) Jobs.move(paths, other.place);
        else if (tab.split && k === Qt.Key_Tab) { tab.side = 1 - tab.side; pane.focusHere(); }
        else if (k === Qt.Key_F10 || ctrl && shift && k === Qt.Key_N) { if (folder.real) pane.create("folder"); }
        else if (k === Qt.Key_F11) Files.keep({ info: !Files.kept.info });
        else if (ctrl && (k === Qt.Key_L || k === Qt.Key_G)) { box.input.forceActiveFocus(); box.input.text = (folder.real ? folder.place === "/" ? "" : folder.place : Prefs.home) + "/"; }
        else if (ctrl && k === Qt.Key_F) { box.input.forceActiveFocus(); box.input.selectAll(); }
        else if (ctrl && (k === Qt.Key_1 || k === Qt.Key_2)) Files.keep({ icons: k === Qt.Key_1 });
        else if (event.modifiers & Qt.AltModifier && (k === Qt.Key_Return || k === Qt.Key_Enter)) { if (pane.count) props.open(pane.chosen); }
        else if (k === Qt.Key_Escape) { if (folder.typed) box.input.text = ""; else pane.only(-1); pane.focusHere(); }
        else return false;
        return true;
    }

    Item {
        id: all
        anchors.fill: parent
        Keys.onPressed: event => { if (root.key(event)) event.accepted = true; }
        HoverHandler { onPointChanged: root.pointer = point.position }

        Places {
            id: side
            width: 208
            height: parent.height
            full: true
            place: root.folder?.place ?? ""
            onChosen: path => { root.folder.go(path); root.pane.focusHere(); }
            onAnother: path => root.add(path, "", true)
            onDropped: (urls, path) => root.pane.land(urls, path, root.pointer.x, root.pointer.y)
            onMenu: (rows, x, y) => menu.show(rows, x, y)
        }
                Item {
            id: body
            anchors { left: side.right; leftMargin: 14; right: info.visible ? info.left : parent.right; top: parent.top; bottom: parent.bottom; rightMargin: 12 }

            // ---- the tabs

            Row {
                id: strip
                y: 14 * grown
                height: 34 * grown
                width: parent.width
                property real grown: root.tabs.length > 1 ? 1 : 0
                Glide on grown { time: 0.26 }
                visible: grown > 0.01
                opacity: grown
                clip: true
                spacing: 4
                Repeater {
                    model: ScriptModel { values: root.tabs }
                    Rectangle {
                        Press { text: label.modelData.folderOf(0).title(label.modelData.folderOf(0).place); onClicked: root.at = label.index }
                        id: label
                        required property var modelData
                        required property int index
                        readonly property bool on: root.at === index
                        property real here: 0           // a new one grows into its place
                        Component.onCompleted: here = 1
                        Glide on here { time: 0.26 }
                        width: Math.min(190, (strip.width - 40) / root.tabs.length - 4) * here
                        opacity: here
                        clip: true
                        height: 34
                        radius: Theme.row(16)
                        color: on ? Theme.picked : tip.hovered || into.containsDrag ? Theme.card : "transparent"
                        Glide on radius {}
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Label { x: 14; width: parent.width - 42; anchors.verticalCenter: parent.verticalCenter; text: label.modelData.folderOf(0).title(label.modelData.folderOf(0).place) + (label.modelData.split ? "  |  " + label.modelData.folderOf(1).title(label.modelData.folderOf(1).place) : ""); strong: label.on; size: 13; color: label.on ? Theme.ink : Theme.soft }
                        HoverHandler { id: tip }
                        TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.shut(label.index) }
                        Button { anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } size: 24; icon.name: Icons.close; opacity: tip.hovered || label.on ? 1 : 0; onClicked: root.shut(label.index) }
                        // Files held over a tab bring it to the front.
                        DropArea { id: into; anchors.fill: parent; keys: ["text/uri-list"]; onEntered: turn.restart(); onExited: turn.stop(); onDropped: drop => { turn.stop(); drop.accept(); root.pane.land(drop.urls, label.modelData.folderOf(label.modelData.side).place, root.pointer.x, root.pointer.y); } Timer { id: turn; interval: 500; onTriggered: root.at = label.index } }
                    }
                }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 28; icon.name: Icons.plus; onClicked: root.add(root.folder.place, "", true) }
            }

            // ---- the way back, the box, and how it is shown

            Row {
                id: ways
                y: strip.y + strip.height + 16 - 8 * strip.grown
                height: 48
                spacing: 6
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; flat: true; icon.name: Icons.back; enabled: (root.folder?.past.length ?? 0) > 0; onClicked: root.folder.back() }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; flat: true; icon.name: Icons.more; enabled: (root.folder?.future.length ?? 0) > 0; onClicked: root.folder.forward() }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; flat: true; icon.name: Icons.up; enabled: root.folder?.place !== "/"; onClicked: root.folder.up() }
            }
            Box {
                id: box
                anchors { left: ways.right; leftMargin: 8; right: looks.left; rightMargin: 8; top: ways.top }
                folder: root.folder
                pane: root.pane
                onChosen: if (root.pane.row) root.enter(root.pane.row)
                onTabbed: root.pane.focusHere()
            }
            Row {
                id: looks
                anchors { right: parent.right; top: ways.top }
                height: 48
                spacing: 6
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; flat: true; icon.name: Files.kept.icons ? Icons.list : Icons.grid; onClicked: Files.keep({ icons: !Files.kept.icons }) }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; flat: true; icon.name: Icons.tiled; on: root.tab?.split ?? false; onClicked: root.tab.two() }
                Button { id: sorter; anchors.verticalCenter: parent.verticalCenter; size: 36; flat: true; icon.name: Icons.sliders; onClicked: { const p = sorter.mapToItem(null, 0, sorter.height + 6); menu.show(root.sorting(), p.x, p.y); } }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; flat: true; icon.name: Icons.info; on: Files.kept.info; onClicked: Files.keep({ info: !Files.kept.info }) }
            }
            Item { id: stage; anchors { left: parent.left; right: parent.right; top: ways.bottom; topMargin: 8; bottom: foot.top; bottomMargin: 4 } }

            // ---- what is chosen, and how much room is left

            Item {
                id: foot
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 10 }
                height: 30
                Label {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    size: 12
                    color: Theme.soft
                    text: {
                        const p = root.pane, f = root.folder;
                        if (!p) return "";
                        const files = p.chosen.filter(r => !r.dir), sum = files.reduce((a, r) => a + r.size, 0), n = p.rows.length;
                        return p.count ? p.count + " selected" + (files.length ? ", " + Files.size(sum) : "") : f.hunting ? "Searching" : n + (n === 1 ? " item" : " items");
                    }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Label { anchors.verticalCenter: parent.verticalCenter; visible: room.free > 0 && (root.folder?.real ?? false); text: Disks.words(room.free) + " free"; size: 12; color: Theme.soft }
                    Slider { visible: Files.kept.icons; width: 170; height: 30; icon: Icons.search; said: ""; value: (Files.kept.zoom - 0.6) / 1.4; onMoved: Files.keep({ zoom: 0.6 + value * 1.4 }) }
                }
                Process { id: room; property real free: 0; readonly property string of: root.folder?.real ? root.folder.place : ""; onOfChanged: Qt.callLater(() => { if (of) running = true; }) ; command: ["stat", "-f", "-c", "%a %S", "--", of]; stdout: StdioCollector { onStreamFinished: { const [a, b] = text.trim().split(" ").map(Number); room.free = a * b || 0; } } }
                Connections { target: Jobs; function onChanged(): void { if (room.of) room.running = true; } }
            }
        }
        InfoPanel { id: info; property real open: Files.kept.info && root.width > 900 ? 1 : 0; Glide on open { time: 0.3 } visible: open > 0.01; opacity: open; clip: true; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 256 * open; pane: root.pane }
    }

    // ---- over it: the menu, and what asks for something

    PopMenu { id: menu; onGone: root.pane?.focusHere() }
    Batch { id: batch; onGone: root.pane?.focusHere() }
    Properties { id: props; onGone: root.pane?.focusHere() }
    Sheet {
        id: sure
        on: Jobs.sure !== null && Files.front === root
        property var what: null
        Connections { target: Jobs; function onSureChanged(): void { if (Jobs.sure) sure.what = Jobs.sure; } }
        bad: true
        title: what?.text ?? ""
        note: what?.more ?? ""
        yes: what?.yes ?? ""
        bare: true
        function close(): void { Jobs.sure = null; root.pane?.focusHere(); }
        onAccepted: { const run = what.run; close(); run(); }
    }
    // A file that is there already is asked about here, over the files.
    Item {
        id: question
        readonly property bool on: Jobs.asking !== null && Jobs.inside === root
        anchors.fill: parent
        z: 50
        visible: board.opacity > 0
        onOnChanged: if (on) asked.forceActiveFocus(); else root.pane?.focusHere()
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: board.opacity * 0.45 }
        MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        Rectangle {
            id: board
            property real rise: question.on ? 0 : 14
            x: (parent.width - width) / 2
            y: Math.max(12, (parent.height - height) * 0.42) + rise
            width: Math.min(500, parent.width - 40)
            height: asked.height
            radius: Theme.r(22)
            color: Theme.card
            border { width: Theme.hair; color: Theme.line }
            opacity: question.on ? 1 : 0
            enabled: question.on
            Fade on opacity {}
            Glide on rise {}
            Question { id: asked; width: parent.width }
        }
        Shortcut { sequence: "Escape"; enabled: question.on; onActivated: Jobs.asking?.cancel() }
    }
}
