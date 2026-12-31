pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// The files of one folder (files/Folder.qml), as a list or as icons. One area over all of them sees the pointer and works out what
// it is on, so a file on the screen is only drawn and nothing else, however many there are. The file manager and the window to
// open and save files both show this.
Item {
    id: root
    required property Folder folder
    property bool active: true
    property bool wantIcons: false
    // The list starts anew then: rows on their way out would stay among the icons.
    property bool fresh: true
    onWantIconsChanged: { fresh = false; icons = wantIcons; fresh = true; come.restart(); }
    // Another folder, and another way to show it, are simply there: nothing slides, it only gets clear.
    property real clear: 1
    NumberAnimation { id: come; target: root; property: "clear"; from: 0.25; to: 1; duration: Theme.t(120); easing.type: Easing.OutQuad }
    Connections { target: root.folder; function onGroupedChanged(): void { root.fresh = false; root.fresh = true; } }
    Component.onCompleted: icons = wantIcons
    property bool icons: false
    property real zoom: 1                       // of the icons
    property bool managing: true                // files can be changed here, not only chosen
    property bool many: true                    // more than one can be chosen
    signal opened(row: var)
    signal another(path: string)
    signal menu(row: var, x: real, y: real)     // without a row it is for the folder
    signal offer(rows: var, x: real, y: real)
    signal touched                              // it is used now
    signal pointed                              // another file is chosen
    signal taken(row: var)                      // by a click or a key, and not by itself
    signal sorted(by: string, down: bool)
    signal batch(rows: var)

    readonly property var rows: folder.rows
    readonly property var places: { const m = new Map(); rows.forEach((f, i) => m.set(f.path, i)); return m; }

    // ---- what is chosen

    property int at: -1                         // the one the keyboard is on
    property int anchor: -1
    property var picked: ({})                   // path -> true
    readonly property var chosen: rows.filter(f => f.path in picked)
    readonly property int count: chosen.length
    readonly property var row: rows[at] ?? null
    function pick(list: var): void { const next = {}; for (const f of list) if (f) next[f.path] = true; picked = next; pointed(); }
    function only(i: int): void { at = anchor = i; pick(i >= 0 ? [rows[i]] : []); show(i); }
    function to(i: int, keys: int): void {
        if (!rows[i]) return;
        if (many && keys & Qt.ShiftModifier) { const from = anchor < 0 ? 0 : anchor; at = i; pick(rows.slice(Math.min(from, i), Math.max(from, i) + 1)); return show(i); }
        if (many && keys & Qt.ControlModifier) { const next = Object.assign({}, picked); if (rows[i].path in next) delete next[rows[i].path]; else next[rows[i].path] = true; picked = next; at = anchor = i; pointed(); return; }
        only(i);
        taken(rows[i]);
    }
    function step(by: int, keys: int): void { if (rows.length) to(Math.max(0, Math.min(rows.length - 1, at < 0 ? (by > 0 ? 0 : rows.length - 1) : at + by)), keys & Qt.ShiftModifier); }
    function show(i: int): void { const l = lines.findIndex(l => l.n && i >= l.from && i < l.from + l.n); if (l >= 0) view.positionViewAtIndex(l, ListView.Contain); }
    function reveal(paths: var): void { const list = rows.filter(f => paths.includes(f.path)); if (!list.length) return; at = anchor = places.get(list[0].path); pick(list); show(at); }
    property var wanted: []                     // to choose when they turn up
    Connections {
        target: root.folder
        function onMoved(): void { root.picked = {}; root.at = root.anchor = -1; root.renaming = ""; view.cancelFlick(); view.positionViewAtBeginning(); }
        function onRead_(same: bool): void {
            if (!same) come.restart();
            Qt.callLater(() => {
                if (root.folder.want) { root.reveal([root.folder.want]); root.folder.want = ""; }
                if (root.wanted.length) { const w = root.wanted, all = w.filter(p => root.places.has(p)); if (all.length) { root.reveal(all); root.wanted = []; } }
                if (root.born && root.places.has(root.born)) { root.reveal([root.born]); root.renaming = root.born; root.born = ""; }
                // What is gone isn't chosen any more, and what is chosen stays the same file.
                const next = {}; let less = false;
                for (const p of Object.keys(root.picked)) if (root.places.has(p)) next[p] = true; else less = true;
                if (less) { root.picked = next; root.pointed(); }
                if (root.at >= root.rows.length) root.at = root.rows.length - 1;
            });
        }
        function onTypedChanged(): void { if (root.folder.typed) Qt.callLater(() => { root.at = root.rows.length ? 0 : -1; root.anchor = root.at; root.pick(root.at >= 0 ? [root.rows[0]] : []); }); }
    }
    Connections { target: Jobs; enabled: root.active && root.managing; function onMade(paths: var): void { const mine = paths.filter(p => (p.replace(/\/[^\/]*$/, "") || "/") === root.folder.place); if (mine.length) { root.wanted = mine; if (root.places.has(mine[0])) root.reveal(mine); } } }

    // ---- as lines: a file, several icons, or a heading

    readonly property int cell: Math.round(124 * zoom)
    readonly property int tall: Math.round(108 * zoom) + 26
    readonly property int across: icons ? Math.max(1, Math.floor((width - 12) / (cell + 4))) : 1
    readonly property real wide: icons ? Math.floor((width - 12) / across) : width
    readonly property var lines: {
        const out = [], grouped = folder.grouped, n = across;
        let last = null, line = null;
        for (let i = 0; i < rows.length; i++) {
            const f = rows[i];
            if (grouped && f.deep === 0) { const g = folder.group(f); if (g !== last) { out.push({ key: "head:" + g, head: g, n: 0 }); last = g; line = null; } }
            if (!icons) out.push({ key: f.path, from: i, n: 1 });
            else if (!line || line.n === n) { line = { key: "line:" + out.length, from: i, n: 1 }; out.push(line); } else line.n++;
        }
        return out;
    }

    // ---- the keyboard. It says whether it had a use for the key.

    property var first: () => false             // the window looks at a key before the list does
    function key(event: var, typing: bool): bool {
        if (first(event)) return true;
        const ctrl = event.modifiers & Qt.ControlModifier, shift = event.modifiers & Qt.ShiftModifier, alt = event.modifiers & Qt.AltModifier, k = event.key, page = Math.max(1, Math.floor(view.height / (icons ? tall : 40)) - 1) * across;
        const files = count ? chosen.map(f => f.path) : [], plain = managing && folder.real;
        if (k === Qt.Key_Down && !alt) step(across, event.modifiers);
        else if (k === Qt.Key_Up && !alt) step(-across, event.modifiers);
        else if (k === Qt.Key_PageDown) step(page, event.modifiers);
        else if (k === Qt.Key_PageUp) step(-page, event.modifiers);
        else if (alt && k === Qt.Key_Left) folder.back();
        else if (alt && k === Qt.Key_Right) folder.forward();
        else if (alt && k === Qt.Key_Up) folder.up();
        else if (!typing && icons && (k === Qt.Key_Left || k === Qt.Key_Right)) step(k === Qt.Key_Left ? -1 : 1, event.modifiers);
        else if (!typing && !icons && (k === Qt.Key_Left || k === Qt.Key_Right) && row?.dir && folder.real) { if ((k === Qt.Key_Right) !== (row.path in folder.open)) folder.toggle(row); }
        else if (!typing && k === Qt.Key_Home) { if (rows.length) to(0, event.modifiers); }
        else if (!typing && k === Qt.Key_End) { if (rows.length) to(rows.length - 1, event.modifiers); }
        else if (!typing && k === Qt.Key_Backspace) folder.up();
        else if (ctrl && !shift && k === Qt.Key_A && many && !(typing && folder.typed)) pick(rows);
        else if (ctrl && shift && k === Qt.Key_A && many) pick(rows.filter(f => !(f.path in picked)));
        else if (ctrl && k === Qt.Key_H) Files.keep({ hidden: !Files.kept.hidden });
        else if (k === Qt.Key_F5) { folder.forget(); folder.look(); }
        else if (!typing && k === Qt.Key_Space && row) look(row);
        else if (managing && ctrl && !typing && k === Qt.Key_C) copy(false);
        else if (plain && ctrl && !typing && k === Qt.Key_X) copy(true);
        else if (plain && ctrl && !typing && k === Qt.Key_V) Jobs.paste(folder.place);
        else if (managing && ctrl && !typing && (k === Qt.Key_Y || shift && k === Qt.Key_Z)) Jobs.redo();
        else if (managing && ctrl && !typing && k === Qt.Key_Z) Jobs.undo();
        else if (plain && ctrl && k === Qt.Key_D && files.length) Jobs.copy(files, folder.place);
        else if (plain && k === Qt.Key_F2 && files.length) rename();
        else if (managing && !typing && k === Qt.Key_Delete && files.length) { if (folder.place === "trash" || shift) Jobs.erase(files); else if (folder.real) Jobs.trash(files); }
        else return false;
        return true;
    }
    function look(row: var): void {
        if (!row.path.startsWith("/")) return;
        // It grows out of the file: where that is in this window, and where the window is.
        const i = places.get(row.path) ?? -1, l = lines.findIndex(x => x.n && i >= x.from && i < x.from + x.n), item = view.itemAtIndex(l), p = item?.mapToItem(null, icons ? 6 + (i - lines[l].from + 0.5) * wide : 40, item.height / 2) ?? Qt.point(width / 2, height / 2);
        Quickshell.execDetached(["env", "PREVIEW_IN=" + Math.round(p.x) + "," + Math.round(p.y), Prefs.home + "/.local/bin/desk-preview", row.path]);
    }
    // Out of an archive the files are unpacked first, to a place that is gone after logging out.
    readonly property string spare: Quickshell.env("XDG_RUNTIME_DIR") + "/desk-files"
    function ready(then: var): void {
        if (!folder.arc) return then(chosen.map(f => f.path));
        const at = spare + "/" + Date.now(), a = folder.arc.file, inner = chosen.map(f => f.inner);
        mk.then = () => Jobs.take(a, inner, at, then);
        mk.command = ["mkdir", "-p", "-m", "700", at];
        mk.running = true;
    }
    Process { id: mk; property var then; onExited: then() }
    function copy(cut: bool): void { if (count) ready(files => Jobs.hold(files, cut)); }

    // ---- a name is changed in its place

    property string renaming: ""
    function rename(): void { if (count > 1) batch(chosen); else if (count) { at = places.get(chosen[0].path); show(at); renaming = chosen[0].path; } }
    // A new one is there at once, and its name can be typed right away.
    function create(kind: string): void {
        if (!folder.real) return;
        const taken = new Set(folder.here.map(f => f.name)), base = kind === "folder" ? "New folder" : "New file", end = kind === "folder" ? "" : ".txt";
        let name = base + end, i = 2;
        while (taken.has(name)) name = base + " (" + i++ + ")" + end;
        const to = (folder.place === "/" ? "/" : folder.place + "/") + name;
        folder.typed = "";
        born = to;
        if (kind === "folder") Jobs.folder(to); else Jobs.file(to);
    }
    property string born: ""
    function named(name: string): void {
        const from = renaming;
        renaming = "";
        const to = name.trim(), old = from.split("/").pop();
        if (from && to && to !== old && !to.includes("/")) { const next = from.slice(0, -old.length) + to; wanted = [next]; Jobs.rename([[from, next]]); }
        keys.forceActiveFocus();
    }
    function focusHere(): void { keys.forceActiveFocus(); }

    // ---- dragging out of it

    property var carried: []                    // paths
    Item {
        id: carrier
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction | Qt.LinkAction
        Drag.proposedAction: Qt.CopyAction
        Drag.mimeData: ({ "text/uri-list": root.carried.map(Files.address).join("\r\n") + "\r\n" })
        Drag.hotSpot: Qt.point(20, 20)
        Drag.onDragFinished: root.carried = []
    }
    Rectangle {
        id: badge
        x: -2000
        width: Math.min(220, badgeText.implicitWidth + 50)
        height: 40
        radius: Theme.row(14)
        color: Theme.raised
        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 17; path: root.count > 1 ? Icons.box : root.row ? Files.icon(root.row, Files.end(root.row)) : Icons.page }
        Label { id: badgeText; x: 38; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; text: root.count > 1 ? root.count + " items" : root.chosen[0]?.name ?? ""; size: 13; strong: true }
    }
    function drag(): void { ready(files => { if (files.length) badge.grabToImage(shot => { carrier.Drag.imageSource = shot.url; carried = files; carrier.Drag.active = true; }); }); }

    // ---- files that are dropped on it

    function land(urls: var, folderPath: string, x: real, y: real): void {
        const files = urls.map(u => Files.plain(String(u))).filter(f => f.startsWith("/")).map(f => f.replace(/(.)\/+$/, "$1"));
        if (!files.length || files.includes(folderPath)) return;
        if (folderPath === "trash") return Jobs.trash(files);
        if (!folderPath.startsWith("/") || files.every(f => (f.replace(/\/[^\/]*$/, "") || "/") === folderPath)) return;
        const name = folder.title(folderPath), n = files.length === 1 ? "" : " " + files.length + " items";
        offer([{ icon: Icons.send, text: "Move" + n + " to " + name, run: () => Jobs.move(files, folderPath) }, { icon: Icons.clip, text: "Copy" + n + " to " + name, run: () => Jobs.copy(files, folderPath) }, { icon: Icons.cable, text: "Link" + n + " in " + name, run: () => Jobs.link(files, folderPath) }, "line", { icon: Icons.close, text: "Cancel", run: () => {} }], x, y);
    }

    // ---- drawing

    readonly property int nameless: 230         // the room of size and time
    Row {
        id: head
        visible: !root.icons
        height: visible ? 26 : 0
        width: parent.width
        component Sort: Item {
            Press { text: "Sort by " + sort.text; onClicked: root.sorted(sort.by, sort.on && !root.folder.down) }
            id: sort
            property string by
            property string text
            property bool ends: false
            readonly property bool on: root.folder.sorts === by
            height: 26
            Label { id: word; anchors { left: sort.ends ? undefined : parent.left; right: sort.ends ? parent.right : undefined; leftMargin: 14; rightMargin: 14; verticalCenter: parent.verticalCenter } text: sort.text + (sort.on ? root.folder.down ? "  ↑" : "  ↓" : ""); size: 12; strong: sort.on; color: sort.on ? Theme.ink : Theme.soft }
        }
        Sort { width: root.width - root.nameless; by: "name"; text: "Name" }
        Sort { width: 110; by: "size"; text: "Size"; ends: true }
        Sort { width: 120; by: "time"; text: "Changed"; ends: true }
    }
    ListView {
        id: view
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: bar.top }
        clip: true
        rebound: Settle {}
        reuseItems: true
        cacheBuffer: 200
        Free { id: free; view: view }
        T.ScrollBar.vertical: Rail { parent: root; z: 2; anchors { top: view.top; right: view.right; bottom: view.bottom } }     // over the area that sees the pointer
        opacity: (root.folder.late ? 0.4 : 1) * root.clear
        model: root.fresh ? shown : null
        ScriptModel { id: shown; values: root.lines; objectProp: "key" }
        readonly property bool glides: root.folder.glides && Theme.pace > 0 && root.rows.length < 300 && !root.icons
        add: Transition { enabled: view.glides; NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.t(160) } }
        remove: Transition { enabled: view.glides; NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(100) } }
        displaced: Transition { enabled: view.glides; NumberAnimation { property: "y"; duration: Theme.t(200); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Theme.t(100) } }
        move: Transition { enabled: view.glides; NumberAnimation { property: "y"; duration: Theme.t(200); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Theme.t(100) } }
        delegate: Item {
            id: line
            required property var modelData
            required property int index
            readonly property var it: root.lines[index] ?? modelData
            readonly property bool heading: !!it.head
            readonly property real nameEnd: words.item?.nameEnd ?? 0
            width: view.width
            height: heading ? 34 : root.icons ? root.tall + 4 : 40
            ListView.onReused: opacity = 1
            Label { visible: line.heading; x: 14; anchors { bottom: parent.bottom; bottomMargin: 6 } text: line.it.head ?? ""; size: 12; strong: true; color: Theme.soft }
            Loader { id: words; anchors.fill: parent; active: !line.heading; sourceComponent: root.icons ? several : single }
            Component { id: single; Strip { f: root.rows[line.it.from] ?? null; number: line.it.from } }
            Component { id: several; Row { x: 6; Repeater { model: line.it.n; Cell { required property int index; number: line.it.from + index; f: root.rows[number] ?? null } } } }
        }
    }
    component Rename: Rectangle {
        id: box
        property var f
        radius: Theme.row(10)
        color: Theme.ground
        border { width: 1.5; color: Theme.second }
        TextInput {
            id: edit
            Component.onDestruction: if (root.editor === edit) root.editor = null
            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
            verticalAlignment: Text.AlignVCenter
            clip: true
            color: Theme.ink
            selectionColor: Theme.ink
            selectedTextColor: Theme.ground
            selectByMouse: true
            font { family: Theme.font; pixelSize: 14 }
            Component.onCompleted: { root.editor = edit; text = box.f.name; forceActiveFocus(); const cut = box.f.dir ? -1 : text.replace(/(\.tar)?\.[^.]+$/, "").length; if (cut > 0) select(0, cut); else selectAll(); }
            Keys.onReturnPressed: root.named(text)
            Keys.onEnterPressed: root.named(text)
            Keys.onEscapePressed: root.named("")
            onActiveFocusChanged: if (!activeFocus && root.renaming) root.named(text)
        }
    }
    function size(f: var): string { if (!f.dir) return Files.size(f.size); const s = folder.sizes[f.path]; return folder.weighs && f.deep === 0 && folder.real ? s === undefined ? "" : Files.size(s) : f.size === 1 ? "1 item" : f.size + " items"; }
    component Strip: Rectangle {
        id: entry
        property var f
        property int number
        readonly property bool on: !!f && f.path in root.picked
        readonly property string dir: f ? f.path.slice(0, -f.name.length - 1) : ""
        readonly property bool far: !!f && f.deep === 0 && !f.from && !root.folder.arc && (dir || "/") !== root.folder.listed        // found further down
        readonly property real nameEnd: called.x + called.width + 8
        radius: Theme.row(12)
        color: root.target === f?.path ? Theme.raised : on ? root.active ? Theme.picked : Theme.raised : root.over === number ? Theme.card : "transparent"
        // Not while the list scrolls: each row shows another file then.
        Hover on color { enabled: !free.busy && !edge.running }
        border { width: root.target === f?.path ? 1.5 : root.at === number && root.keyed && root.active ? 1 : 0; color: root.target === f?.path ? Theme.second : Theme.soft }
        opacity: f && (f.name.startsWith(".") || Jobs.cutting.has(f.path)) ? 0.55 : 1
        readonly property int inset: 8 + (f?.deep ?? 0) * 22
        Icon { visible: !!entry.f?.dir && root.managing && root.folder.real; x: entry.inset; anchors.verticalCenter: parent.verticalCenter; size: 12; path: Icons.more; rotation: entry.f?.path in root.folder.open ? 90 : 0; color: Theme.soft; Behavior on rotation { enabled: !free.busy; NumberAnimation { duration: Theme.t(220); easing.type: Easing.OutQuint } } }
        Picture { x: entry.inset + (root.managing ? 18 : 0); anchors.verticalCenter: parent.verticalCenter; width: 32; height: 32; f: entry.f; behind: entry.color.a > 0 ? entry.color : Theme.ground }
        Label { id: called; visible: !name.active; x: entry.inset + (root.managing ? 60 : 42); width: Math.min(implicitWidth, parent.width - x - root.nameless - (entry.far ? 120 : 0)); anchors.verticalCenter: parent.verticalCenter; value: false; text: (entry.f?.name ?? "") + (entry.f?.link ? "  →" : ""); elide: Text.ElideMiddle; strong: entry.on; color: entry.f?.broken ? Theme.alert : Theme.ink }
        Loader { id: name; active: !!entry.f && root.renaming === entry.f.path; x: called.x - 8; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - root.nameless; height: 32; sourceComponent: Rename { f: entry.f } }
        Label { visible: entry.far || !!entry.f?.from; anchors { left: called.right; leftMargin: 12; right: weight.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: { const d = entry.f?.from ? entry.f.from.replace(/\/[^\/]*$/, "") : entry.dir; return root.folder.real && d.startsWith(root.folder.place + "/") ? d.slice(root.folder.place.length + 1) : d.replace(Prefs.home, "~"); } elide: Text.ElideLeft; size: 12; color: Theme.soft }
        Label { id: weight; anchors { right: parent.right; rightMargin: 134; verticalCenter: parent.verticalCenter } value: true; text: entry.f ? root.size(entry.f) : ""; size: 12; color: Theme.soft }
        Label { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } value: true; text: entry.f?.time ? Files.when(entry.f.time) : ""; size: 12; color: Theme.soft }
    }
    component Cell: Item {
        id: cell
        property var f
        property int number
        readonly property bool on: !!f && f.path in root.picked
        width: root.wide
        height: root.tall
        opacity: f && (f.name.startsWith(".") || Jobs.cutting.has(f.path)) ? 0.55 : 1
        Rectangle { anchors { fill: parent; margins: 2 } radius: Theme.row(16); color: root.target === cell.f?.path || cell.on ? Theme.picked : root.over === cell.number ? Theme.card : "transparent"; Hover on color { enabled: !free.busy && !edge.running } border { width: root.target === cell.f?.path ? 1.5 : root.at === cell.number && root.keyed && root.active ? 1 : 0; color: root.target === cell.f?.path ? Theme.second : Theme.soft } }
        Picture { anchors.horizontalCenter: parent.horizontalCenter; y: 10; width: root.cell - 12; height: root.tall - 48; f: cell.f; large: true; behind: cell.on ? Theme.picked : root.over === cell.number ? Theme.card : Theme.ground }
        Label { visible: !name.active; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 } width: Math.min(implicitWidth, parent.width - 14); horizontalAlignment: Text.AlignHCenter; value: false; text: cell.f?.name ?? ""; elide: Text.ElideMiddle; size: 12; strong: cell.on; color: cell.f?.broken ? Theme.alert : Theme.ink }
        Loader { id: name; active: !!cell.f && root.renaming === cell.f.path; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 } width: parent.width - 4; height: 28; sourceComponent: Rename { f: cell.f } }
    }
    Column {
        anchors.centerIn: view
        visible: !root.rows.length && root.folder.listed === root.folder.shown && !root.folder.hunting
        spacing: 6
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.folder.problem || (root.folder.typed && !root.folder.typed.endsWith("/") ? "No results" : root.folder.place === "trash" ? "The trash is empty" : "Empty"); size: 15; color: Theme.soft }
    }

    // ---- the pointer

    property int over: -1                       // the row it is on
    property bool keyed: false                  // the keyboard was used last
    property Item editor: null                  // the field with a name that is being changed
    property bool writing: false                // the pointer is on it
    function inside(x: real, y: real): bool { return editor !== null && editor.contains(editor.mapFromItem(hand, x, y)); }
    onEditorChanged: if (!editor) writing = false
    // Also when the files move under a pointer that rests
    function again(): void { if (hand.containsMouse && !hand.pressed) over = hit(hand.mouseX, hand.mouseY).row; }
    onLinesChanged: Qt.callLater(again)
    onTallChanged: Qt.callLater(again)
    Connections { target: view; function onContentYChanged(): void { Qt.callLater(root.again); } }
    // { row, folds: on the little arrow, name: on what is written, and not beside it }
    function hit(x: real, y: real): var {
        const l = view.indexAt(10, y + view.contentY), it = lines[l];
        if (!it || !it.n) return { row: -1 };
        if (icons) { const c = Math.floor((x - 6) / wide); return c < 0 || c >= it.n ? { row: -1 } : { row: it.from + c, name: true }; }
        const f = rows[it.from], inset = 8 + (f?.deep ?? 0) * 22;
        return { row: it.from, folds: managing && folder.real && f?.dir && x >= inset - 6 && x < inset + 18, name: x < (view.itemAtIndex(l)?.nameEnd ?? 200) };
    }
    MouseArea {
        id: hand
        anchors.fill: view
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton
        cursorShape: root.writing ? Qt.IBeamCursor : Qt.ArrowCursor
        property point from
        property int on: -1                     // what was pressed
        property bool dragging: false
        property bool later: false              // it was chosen already: a click only then leaves just this one
        property var kept: ({})
        onExited: root.over = -1
        onPressed: mouse => {
            if (root.inside(mouse.x, mouse.y)) { mouse.accepted = false; return; }
            root.touched();
            root.keyed = false;
            keys.forceActiveFocus();
            if (mouse.button === Qt.BackButton) return root.folder.back();
            if (mouse.button === Qt.ForwardButton) return root.folder.forward();
            const h = root.hit(mouse.x, mouse.y), f = root.rows[h.row], mods = mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier);
            from = Qt.point(mouse.x, mouse.y);
            dragging = later = false;
            on = h.row;
            if (mouse.button === Qt.MiddleButton) { if (f?.dir) root.another(f.path); on = -1; return; }
            if (mouse.button === Qt.RightButton) {
                if (f && !(f.path in root.picked)) root.only(h.row); else if (!f) root.pick([]);
                const p = mapToItem(null, mouse.x, mouse.y);
                root.menu(f ?? null, p.x, p.y);
                on = -1;
                return;
            }
            if (h.folds) { root.folder.toggle(f); on = -1; return; }
            // Beside the names a drag chooses files. On a name it takes them along.
            if (!f || !h.name && !(f.path in root.picked)) { on = -1; kept = mods ? root.picked : {}; if (!f) { if (!mods) root.pick([]); } else root.to(h.row, mods); band.free = root.many; return; }
            band.free = false;
            if (f.path in root.picked && !mods) later = true; else root.to(h.row, mods);
        }
        onPositionChanged: mouse => {
            if (!pressed) { root.writing = root.inside(mouse.x, mouse.y); root.over = root.hit(mouse.x, mouse.y).row; return; }
            if (!(pressedButtons & Qt.LeftButton) || Math.hypot(mouse.x - from.x, mouse.y - from.y) < 8 && !dragging && !band.visible) return;
            if (on >= 0) { if (!dragging && root.managing) { dragging = true; later = false; root.drag(); } return; }
            if (!band.free) return;
            if (!band.visible) band.start(from);
            band.to(mouse.x, mouse.y);
        }
        onReleased: mouse => { if (later && !dragging) root.only(on); band.end(); dragging = false; }
        onCanceled: { band.end(); dragging = false; }
        onDoubleClicked: mouse => { if (mouse.button !== Qt.LeftButton) return; const h = root.hit(mouse.x, mouse.y); if (h.folds) return; if (root.rows[h.row]) root.opened(root.rows[h.row]); else if (root.managing) root.folder.up(); }
        onWheel: wheel => {
            wheel.accepted = root.icons && (wheel.modifiers & Qt.ControlModifier) !== 0;
            if (wheel.accepted && wheel.angleDelta.y) Files.keep({ zoom: Math.max(0.6, Math.min(2, Files.kept.zoom * Math.pow(1.1, wheel.angleDelta.y / (wheel.phase === Qt.NoScrollPhase ? 120 : 360)))) });
        }
    }
    // The frame around several files. It is kept in the list's own coordinates, so it can be longer than what is seen.
    Rectangle {
        id: band
        property bool free: false
        property point a
        property point b
        visible: false
        x: Math.min(a.x, b.x)
        readonly property real from: Math.max(0, Math.min(a.y, b.y) - view.contentY)
        y: view.y + from
        width: Math.abs(a.x - b.x)
        height: Math.max(0, Math.min(view.height, Math.max(a.y, b.y) - view.contentY) - from)
        radius: 6
        color: Qt.alpha(Theme.second, 0.1)
        border { width: 1; color: Theme.second }
        function start(p: point): void { a = b = Qt.point(p.x, p.y + view.contentY); visible = true; }
        function to(x: real, y: real): void { b = Qt.point(x, y + view.contentY); edge.by = y < 24 ? -1 : y > view.height - 24 ? 1 : 0; choose(); }
        function end(): void { visible = false; edge.by = 0; }
        function choose(): void {
            const top = Math.min(a.y, b.y), low = Math.max(a.y, b.y), left = Math.min(a.x, b.x), right = Math.max(a.x, b.x), next = Object.assign({}, hand.kept);
            let y = view.originY;
            for (const l of root.lines) {
                const h = l.head ? 34 : root.icons ? root.tall + 4 : 40;
                if (y > low) break;
                if (l.n && y + h > top) for (let c = 0; c < l.n; c++) if (!root.icons || 6 + c * root.wide < right && 6 + (c + 1) * root.wide > left) next[root.rows[l.from + c].path] = true;
                y += h;
            }
            root.picked = next;
            root.pointed();
        }
    }
    FrameAnimation { id: edge; property int by: 0; running: by !== 0; onTriggered: { const far = by * 560 * Math.min(0.05, frameTime); const to = Math.max(view.originY, Math.min(view.originY + view.contentHeight - view.height, view.contentY + far)); const was = view.contentY; if (to === was) return; view.contentY = to; if (band.visible) { band.b = Qt.point(band.b.x, band.b.y + to - was); band.choose(); } } }

    property string target: ""                  // the folder files are held over
    DropArea {
        id: fall
        anchors.fill: view
        enabled: root.managing
        keys: ["text/uri-list"]
        function aim(x: real, y: real): void {
            const f = root.rows[root.hit(x, y).row], to = f?.dir && !root.carried.includes(f.path) && f.path.startsWith("/") ? f.path : "";
            if (to !== root.target) { root.target = to; if (to) spring.restart(); else spring.stop(); }
            edge.by = y < 30 ? -1 : y > view.height - 30 ? 1 : 0;
        }
        onEntered: drag => aim(drag.x, drag.y)
        onPositionChanged: drag => aim(drag.x, drag.y)
        onExited: { root.target = ""; spring.stop(); edge.by = 0; }
        onDropped: drop => { const to = root.target || root.folder.place; root.target = ""; spring.stop(); edge.by = 0; drop.accept(Qt.CopyAction); const p = mapToItem(null, drop.x, drop.y); root.touched(); root.land(drop.urls, to, p.x, p.y); }
    }
    // Held over a folder for a while, it opens.
    Timer { id: spring; interval: 900; onTriggered: { const to = root.target; root.target = ""; if (to) root.folder.go(to); } }
    Rectangle { anchors.fill: view; radius: Theme.row(16); color: "transparent"; border { width: 1.5; color: Theme.second } visible: fall.containsDrag && !root.target && root.folder.real }

    // ---- what was copied can be left here

    Rectangle {
        id: bar
        readonly property bool on: root.managing && root.active && root.folder.real && Jobs.held !== null && !hidden
        property bool hidden: false
        Connections { target: Jobs; function onHeldChanged(): void { bar.hidden = false; } function onPasted(): void { bar.hidden = true; } }
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: on ? 44 : 0
        visible: height > 0
        clip: true
        radius: Theme.knob(44)
        color: Theme.raised
        Glide on height {}
        Icon { x: 14; y: 14; size: 16; path: Icons.clip }
        Label { x: 40; y: 0; height: 44; verticalAlignment: Text.AlignVCenter; width: parent.width - 220; text: { const n = Jobs.held?.files.length ?? 0; return (n === 1 ? Jobs.nameOf(Jobs.held.files[0]) : n + " items") + (Jobs.held?.cut ? " cut" : " copied"); } }
        Row { anchors { right: parent.right; rightMargin: 8 } height: 44; spacing: 6; Pick { anchors.verticalCenter: parent.verticalCenter; text: Jobs.held?.cut ? "Move here" : "Paste here"; highlighted: true; onClicked: Jobs.paste(root.folder.place) } Button { anchors.verticalCenter: parent.verticalCenter; size: 28; icon.name: Icons.close; onClicked: bar.hidden = true } }
    }

    Item {
        id: keys
        focus: true
        activeFocusOnTab: true
        Keys.onPressed: event => { root.keyed = true; if (root.key(event, false)) event.accepted = true; else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { event.accepted = true; if (root.count === 1) root.opened(root.chosen[0]); else if (root.row) root.opened(root.row); } else if (event.text && event.text >= " " && event.key !== Qt.Key_Delete && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier))) { event.accepted = true; root.typedHere(event.text); } }
    }
    signal typedHere(text: string)              // a letter: it belongs in the box
}
