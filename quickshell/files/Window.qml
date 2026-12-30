pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Opens and saves files, for every app. It is the file manager with other buttons: the same places, box and list
// (files/Manager.qml).
FloatingWindow {
    id: root
    required property string modelData          // the socket of who asks
    property var ask: null
    readonly property string mode: ask?.mode ?? "open"
    readonly property bool saving: mode === "save"
    title: mode === "folder" ? "Choose folder" : saving ? "Save file" : "Open file"
    visible: ask !== null
    implicitWidth: 1040
    implicitHeight: 680
    minimumSize: Qt.size(680, 440)
    color: Theme.ground
    onClosed: answer([])

    Socket {
        id: line
        path: root.modelData
        connected: true
        parser: SplitParser { onRead: data => root.start(JSON.parse(data)) }
        onConnectionStateChanged: if (!connected) Files.done(root.modelData)
    }
    function answer(paths: var): void {
        if (paths.length) Files.keep({ [saving ? "save" : "open"]: paths[0].replace(/\/[^\/]*$/, "") || "/" });
        line.write(JSON.stringify({ paths, filter }) + "\n");
        line.flush();
        Files.done(modelData);
    }
    function start(what: var): void {
        filter = what.filter ?? 0;
        ask = what;
        name.text = what.name ?? "";
        Files.lookThumbs();
        folder.go(what.folder || Files.kept[what.mode === "save" ? "save" : "open"] || Prefs.home + "/Downloads");
        ready();
    }
    // Typing goes to the name, or to the search.
    function ready(): void { if (!saving) return box.input.forceActiveFocus(); name.input.forceActiveFocus(); name.input.select(0, /.\.[^.]+$/.test(name.text) ? name.text.replace(/(\.tar)?\.[^.]+$/, "").length : name.text.length); }

    // Which files the app wants
    property int filter: 0
    readonly property var fits: {
        const rules = Array.from(ask?.filters?.[filter]?.rules ?? []);
        const globs = [].concat(...rules.map(([kind, what]) => kind === 0 ? [what] : Files.endings(what))).map(g => g.replace(/\[(\w)\w\]/g, "$1"));
        if (!globs.length || globs.includes("*") || globs.includes("*.*")) return null;
        return new RegExp("^(" + globs.map(g => g.replace(/[.+^${}()|\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\?/g, ".")).join("|") + ")$", "i");
    }
    Folder {
        id: folder
        live: root.ask !== null
        hidden: Files.kept.hidden
        by: Files.kept.pickBy
        down: Files.kept.pickDown
        onlyFolders: root.mode === "folder"
        wants: root.fits
        places: side.paths
    }

    // ---- the name to save as. A click on a file takes its name, and the one from before can be brought back.

    property string mine: ""                    // what was there before the click
    property string taken: ""                   // what the click made of it
    function take(row: var): void {
        if (!saving || row.dir) return;
        if (name.text !== taken) mine = name.text;
        name.text = taken = row.name;
    }
    readonly property bool lost: saving && mine !== "" && name.text === taken && mine !== taken
    function giveBack(): void { name.text = mine; view.only(-1); ready(); }

    // ---- what happens with it

    readonly property var twin: saving ? folder.here.find(f => f.name === name.text.trim() && !f.dir) ?? null : null
    readonly property var files: view.chosen.filter(f => !f.dir)
    readonly property bool can: saving ? name.text.trim() !== "" && !name.text.includes("/") && folder.real : mode === "folder" ? view.count > 0 || folder.real : view.count > 0
    function enter(row: var): void {
        if (row.dir) folder.go(row.path);
        else if (saving) { take(row); accept(); }
        else answer(files.length > 1 ? files.map(f => f.path) : [row.path]);
    }
    function whole(called: string): string { return (folder.place === "/" ? "" : folder.place) + "/" + called; }
    function accept(): void {
        if (!can) return;
        if (saving && twin) sure.on = true;
        else if (saving) answer([whole(name.text.trim())]);
        else if (mode === "folder") answer(view.count ? view.chosen.map(f => f.path) : [folder.place]);
        else if (files.length) answer(files.map(f => f.path));
        else enter(view.chosen[0]);
    }
    function key(event: var): bool {
        const ctrl = event.modifiers & Qt.ControlModifier, k = event.key;
        if (k === Qt.Key_Escape) { if (view.renaming) return false; if (folder.typed) box.input.text = ""; else answer([]); }
        else if (ctrl && k === Qt.Key_L) { box.input.forceActiveFocus(); box.input.text = (folder.real ? folder.place === "/" ? "" : folder.place : Prefs.home) + "/"; }
        else if (ctrl && k === Qt.Key_F) { box.input.forceActiveFocus(); box.input.selectAll(); }
        else if (ctrl && (k === Qt.Key_1 || k === Qt.Key_2)) Files.keep({ pickIcons: k === Qt.Key_1 });
        else if (ctrl && k === Qt.Key_Z && lost) giveBack();
        else if (k === Qt.Key_F10 || ctrl && k === Qt.Key_N) { if (folder.real) view.create("folder"); }
        else return false;
        return true;
    }
    function sorting(): var {
        const k = Files.kept, by = (id, text) => ({ icon: Icons.sliders, text, on: k.pickBy === id, run: () => Files.keep({ pickBy: id, pickDown: false }) });
        return [by("name", "By name"), by("time", "By date"), by("size", "By size"), by("kind", "By kind"), "line", { icon: Icons.again, text: "Reverse order", on: k.pickDown, run: () => Files.keep({ pickDown: !k.pickDown }) }, { icon: Icons.eye, text: "Hidden files", key: "Ctrl H", on: k.hidden, run: () => Files.keep({ hidden: !k.hidden }) }];
    }
    function choices(row: var): var {
        const files = view.chosen.map(f => f.path);
        if (!row) return [folder.real && { icon: Icons.folder, text: "New folder", key: "F10", run: () => view.create("folder") }, ...sorting()];
        return [
            { icon: Icons.eye, text: "Quick look", key: "Space", run: () => view.look(row) },
            row.dir && { icon: Icons.window, text: "Show in Files", run: () => Files.show(row.path, []) },
            !row.dir && { icon: Icons.window, text: "Show in Files", run: () => Files.reveal(files) },
            folder.real && files.length === 1 && { icon: Icons.pen, text: "Rename", run: () => view.rename() },
            folder.real && { icon: Icons.bin, text: "Move to trash", bad: true, run: () => Jobs.trash(files) }
        ];
    }

    Item {
        id: all
        anchors.fill: parent
        Keys.onPressed: event => { if (root.key(event)) event.accepted = true; }

        Places {
            id: side
            width: 208
            height: parent.height
            place: folder.place
            saving: root.saving
            onChosen: path => { folder.go(path); root.ready(); }
        }
        Rectangle { x: side.width; width: 1; height: parent.height; color: Theme.raised }
        Item {
            id: body
            anchors { left: side.right; leftMargin: 12; right: parent.right; rightMargin: 12; top: parent.top; bottom: parent.bottom }
            Row {
                id: ways
                y: 16
                height: 48
                spacing: 6
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; icon: Icons.back; enabledHere: folder.past.length > 0; onTapped: folder.back() }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; icon: Icons.up; enabledHere: folder.place !== "/"; onTapped: folder.up() }
            }
            Box {
                id: box
                anchors { left: ways.right; leftMargin: 8; right: looks.left; rightMargin: 8; top: ways.top }
                folder: folder
                pane: view
                onTabbed: if (root.saving) root.ready(); else view.focusHere()
                onChosen: {
                    const row = view.chosen[0];
                    // A path to a file that isn't there yet is where to save it.
                    if (root.saving && folder.isPath && !row?.dir) { const to = folder.shown, last = folder.typed.split("/").pop(); folder.go(to); name.text = last; root.ready(); }
                    else if (row?.dir) folder.go(row.path);
                    else if (root.saving && row) { root.take(row); root.ready(); }
                    else if (row) root.enter(row);
                    else if (!folder.typed) root.accept();
                }
            }
            Row {
                id: looks
                anchors { right: parent.right; top: ways.top }
                height: 48
                spacing: 6
                Button { visible: root.mode !== "open"; anchors.verticalCenter: parent.verticalCenter; size: 36; icon: Icons.plus; enabledHere: folder.real; onTapped: view.create("folder") }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 36; icon: Files.kept.pickIcons ? Icons.list : Icons.grid; onTapped: Files.keep({ pickIcons: !Files.kept.pickIcons }) }
                Button { id: sorter; anchors.verticalCenter: parent.verticalCenter; size: 36; icon: Icons.sliders; onTapped: { const p = sorter.mapToItem(null, 0, sorter.height + 6); menu.show(root.sorting(), p.x, p.y); } }
            }
            Crumbs { id: way; x: 4; y: 72; width: parent.width - 8; place: folder.shown; onChosen: path => folder.go(path) }
            Pane {
                id: view
                anchors { left: parent.left; right: parent.right; top: way.bottom; topMargin: 4; bottom: foot.top; bottomMargin: 10 }
                folder: folder
                managing: false
                many: root.ask?.multiple ?? false
                icons: Files.kept.pickIcons
                zoom: Files.kept.zoom
                first: root.key
                onSorted: (by, down) => Files.keep({ pickBy: by, pickDown: down })
                onOpened: row => root.enter(row)
                onTaken: row => root.take(row)
                onMenu: (row, x, y) => menu.show(root.choices(row), x, y)
                onTypedHere: text => { box.input.forceActiveFocus(); box.input.insert(box.input.length, text); }
            }
            // A file dragged here from the file manager is chosen.
            DropArea {
                anchors.fill: view
                keys: ["text/uri-list"]
                onDropped: drop => { const paths = drop.urls.map(u => Files.plain(String(u)).replace(/(.)\/+$/, "$1")); if (!paths.length) return; drop.accept(Qt.CopyAction); view.wanted = paths; const to = paths[0].replace(/\/[^\/]*$/, "") || "/"; if (to === folder.place) view.reveal(paths); else folder.go(to); }
            }

            // ---- the name, which files are shown, and what happens

            Column {
                id: foot
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 14 }
                spacing: 10
                Rectangle { x: -12; width: parent.width + 24; height: 1; color: Theme.raised }
                Item {
                    visible: root.saving
                    width: parent.width
                    height: 40
                    Label { anchors.verticalCenter: parent.verticalCenter; text: "Name"; size: 13; color: Theme.soft }
                    Field {
                        id: name
                        x: 60
                        width: parent.width - x
                        input.Keys.onUpPressed: event => view.key(event, true)
                        input.Keys.onDownPressed: event => view.key(event, true)
                        onAccepted: root.accept()
                    }
                    Button { visible: root.lost; anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } size: 30; icon: Icons.undo; onTapped: root.giveBack() }
                }
                Item {
                    width: parent.width
                    height: 36
                    Row {
                        id: kinds
                        visible: (root.ask?.filters?.length ?? 0) > 1
                        height: parent.height
                        spacing: 6
                        Label { width: 54; anchors.verticalCenter: parent.verticalCenter; text: "Show"; size: 13; color: Theme.soft }
                        Repeater {
                            model: kinds.visible ? root.ask.filters.slice(0, 4) : []
                            Pick { required property var modelData; required property int index; anchors.verticalCenter: parent.verticalCenter; text: modelData.name.length > 24 ? modelData.name.slice(0, 22) + "…" : modelData.name; on: root.filter === index; onTapped: root.filter = index }
                        }
                    }
                    Label { visible: !kinds.visible && text !== ""; anchors.verticalCenter: parent.verticalCenter; size: 12; value: false; color: Theme.soft; text: root.files.length > 1 ? root.files.length + " selected, " + Files.size(root.files.reduce((a, f) => a + f.size, 0)) : "" }
                    Row {
                        anchors.right: parent.right
                        spacing: 8
                        component Do: Rectangle {
                            id: act
                            property string text
                            property bool main: false
                            signal tapped
                            width: Math.max(92, said.implicitWidth + 32)
                            height: 36
                            radius: Theme.r(13)
                            color: main ? Theme.accent : on.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                            opacity: enabled ? 1 : 0.4
                            Behavior on color { ColorAnimation { duration: Theme.fast } }
                            Label { id: said; anchors.centerIn: parent; text: act.text; size: 13; strong: true; color: act.main ? Theme.ground : Theme.ink }
                            HoverHandler { id: on; cursorShape: Qt.PointingHandCursor }
                            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: act.tapped() }
                        }
                        Do { text: "Cancel"; onTapped: root.answer([]) }
                        Do {
                            main: true
                            enabled: root.can
                            text: root.files.length > 1 ? "Open " + root.files.length : root.ask?.accept || (root.saving ? "Save" : root.mode === "folder" ? "Choose" : view.chosen[0]?.dir ? "Go in" : "Open")
                            onTapped: root.accept()
                        }
                    }
                }
            }
        }
    }
    Choices { id: menu }
    Sheet {
        id: sure
        f: root.twin
        title: "Replace \"" + name.text.trim() + "\"?"
        note: folder.title(folder.place) + " has a file with this name" + (root.twin ? ", " + Files.size(root.twin.size) + ", from " + Files.when(root.twin.time) + "." : ".")
        yes: "Replace"
        bad: true
        bare: true
        onGone: root.ready()
        // The name with a number that is free
        readonly property string free: { const all = new Set(folder.here.map(f => f.name)), n = name.text.trim(), m = /^(.+?)((?:\.tar)?\.[^.]+)?$/.exec(n); if (!m) return n; let i = 2; while (all.has(m[1] + " (" + i + ")" + (m[2] ?? ""))) i++; return m[1] + " (" + i + ")" + (m[2] ?? ""); }
        also: [{ text: "Keep both", run: () => root.answer([root.whole(sure.free)]) }]
        onAccepted: root.answer([root.whole(name.text.trim())])
    }
}
