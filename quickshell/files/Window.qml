pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Opens and saves files, for every app. The box at the top is always ready: words search, first here and then in every
// folder below, and what starts with / or ~ is a path that Tab completes.
FloatingWindow {
    id: root
    required property string modelData          // the socket of who asks
    property var ask: null
    readonly property string mode: ask?.mode ?? "open"
    readonly property bool saving: mode === "save"
    readonly property bool many: ask?.multiple ?? false
    title: mode === "folder" ? "Choose folder" : saving ? "Save file" : "Open file"
    visible: ask !== null
    implicitWidth: 1000
    implicitHeight: 660
    minimumSize: Qt.size(640, 420)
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
        go(what.folder || Files.kept[what.mode === "save" ? "save" : "open"] || Prefs.home + "/Downloads");
        if (saving) { name.input.forceActiveFocus(); name.input.select(0, /\.[^.]+$/.test(name.text) ? name.text.replace(/(\.tar)?\.[^.]+$/, "").length : name.text.length); }
        else input.forceActiveFocus();
    }

    // ---- where you are

    property string folder: ""                  // or "recent"
    property var past: []
    property string typed: ""
    readonly property bool isPath: /^(\/|~|\.\.?\/)/.test(typed)
    // While a path is typed, its folder is shown.
    readonly property string shown: {
        if (!isPath) return folder;
        const full = typed.replace(/^~(?=\/|$)/, Prefs.home).replace(/^\.\//, folder + "/").replace(/^\.\.\//, folder.replace(/\/[^\/]*$/, "") + "/");
        return full.replace(/\/[^\/]*$/, "") || "/";
    }
    onShownChanged: look()
    function go(to: string): void {
        const next = to.length > 1 ? to.replace(/\/+$/, "") : to;
        if (folder && folder !== next) past = [...past, folder];
        input.text = "";
        picked = [];
        folder = next;
    }
    function up(): void { if (folder !== "/" && folder !== "recent") go(folder.replace(/\/[^\/]*$/, "") || "/"); }
    function back(): void { if (!past.length) return; const to = past[past.length - 1]; go(to); past = past.slice(0, -2); }

    // ---- what is there: { path, name, dir, size, time }

    // The folder you come from stays until the next one is read. Only one that takes its time makes it pale.
    property string listed: ""                  // the folder `here` is of
    property bool late: false
    Timer { id: slow; interval: 150; onTriggered: root.late = true }
    // Rows glide when the same folder changes, or while you type. A new folder is there at once.
    property bool glides: false
    Timer { id: still; interval: 260; onTriggered: root.glides = true }
    property var thumbs: new Set()              // the names of the small pictures there are
    Process { running: true; command: ["ls", Prefs.home + "/.cache/thumbnails/normal"]; stdout: StdioCollector { onStreamFinished: root.thumbs = new Set(text.split("\n")) } }
    property var here: []
    property var found: []                      // in the folders below
    readonly property string shape: "%y%Y\\t%s\\t%T@\\t%p\\0"
    function read(text: string): var {
        return text.split("\0").filter(Boolean).map(l => {
            const [kind, size, time, ...rest] = l.split("\t"), path = rest.join("\t");
            return { path, name: path.split("/").pop(), dir: kind[1] === "d", size: Number(size), time: Number(time) * 1000 };
        });
    }
    function look(): void {
        if (!shown || !ask) return;
        list.command = shown === "recent"
            ? ["sh", "-c", 'shape=$1; shift; fdfind -0 -t f --max-depth 4 --changed-within 3weeks -E node_modules . "$@" 2>/dev/null | xargs -0 -r sh -c \'shape=$1; shift; find "$@" -maxdepth 0 -printf "$shape"\' _ "$shape"', "recent", shape, ...places.slice(1).map(p => p.path).filter(p => p !== Prefs.home)]
            : ["find", shown === "/" ? "/" : shown + "/", "-mindepth", "1", "-maxdepth", "1", "-printf", shape.replace("%p", "%f")];
        list.of = shown;
        if (shown !== listed) { glides = false; slow.restart(); }
        list.running = false;
        list.running = true;
    }
    Process {
        id: list
        property string of
        stdout: StdioCollector { onStreamFinished: { const base = list.of === "recent" ? "" : list.of === "/" ? "/" : list.of + "/"; if (list.of === root.shown) { slow.stop(); root.late = false; still.restart(); root.listed = list.of; root.here = root.read(text).map(f => Object.assign(f, { path: base + f.path })); root.found = []; root.at = root.isPath || root.typed ? 0 : -1; root.hunt(); } } }
    }
    // Files that come and go while it is open
    FolderListModel { id: watch; folder: root.ask && root.shown && root.shown !== "recent" ? "file://" + encodeURI(root.shown).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""; showDotAndDotDot: false; onCountChanged: if (root.listed === root.shown && !list.running) again.restart() }
    Timer { id: again; interval: 200; onTriggered: root.look() }
    onTypedChanged: { at = typed ? 0 : -1; found = []; if (!isPath && typed.trim().length > 1 && folder !== "recent") later.restart(); else later.stop(); }
    Timer { id: later; interval: 130; onTriggered: root.hunt() }
    function hunt(): void {
        if (isPath || typed.trim().length < 2 || folder === "recent") return;
        const pattern = typed.trim().split(/\s+/).map(w => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*");
        search.of = typed;
        search.command = ["sh", "-c", 'timeout 4 fdfind -0 -i -I --min-depth 2 --max-results 150 $1 $2 -E node_modules -E __pycache__ -E .git -- "$3" "$4" | xargs -0 -r sh -c \'shape=$1; shift; find "$@" -maxdepth 0 -printf "$shape"\' _ "$5"', "search", Files.kept.hidden ? "-H" : "--no-hidden", mode === "folder" ? "-td" : "--follow", pattern, folder, shape];
        search.running = false;
        search.running = true;
    }
    Process { id: search; property string of; stdout: StdioCollector { onStreamFinished: if (search.of === root.typed) root.found = root.read(text) } }

    // Which files the app wants
    property int filter: 0
    readonly property var fits: {
        const rules = Array.from(ask?.filters?.[filter]?.rules ?? []);
        const globs = [].concat(...rules.map(([kind, what]) => kind === 0 ? [what] : Files.endings(what))).map(g => g.replace(/\[(\w)\w\]/g, "$1"));
        if (!globs.length || globs.includes("*") || globs.includes("*.*")) return null;
        return new RegExp("^(" + globs.map(g => g.replace(/[.+^${}()|\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\?/g, ".")).join("|") + ")$", "i");
    }
    readonly property var rows: {
        const words = isPath ? [] : typed.trim().toLowerCase().split(/\s+/).filter(Boolean), start = isPath ? typed.split("/").pop().toLowerCase() : "";
        const ok = f => (Files.kept.hidden || start.startsWith(".") || !f.name.startsWith(".")) && (f.dir || mode !== "folder" && (!fits || fits.test(f.name)));
        const by = Files.kept.newest || shown === "recent" ? (a, b) => b.time - a.time || a.name.localeCompare(b.name, undefined, { numeric: true }) : (a, b) => a.name.localeCompare(b.name, undefined, { numeric: true });
        const first = f => words.length && f.name.toLowerCase().startsWith(words[0]) ? 0 : 1;
        const near = here.filter(f => ok(f) && (isPath ? f.name.toLowerCase().startsWith(start) : words.every(w => f.name.toLowerCase().includes(w))));
        near.sort((a, b) => first(a) - first(b) || b.dir - a.dir || (a.dir ? a.name.localeCompare(b.name, undefined, { numeric: true }) : by(a, b)));
        return [...near, ...found.filter(ok).sort((a, b) => first(a) - first(b) || by(a, b))].slice(0, 600);
    }

    // ---- what is chosen

    property int at: -1
    property var picked: []
    readonly property var chosen: rows[at] ?? null
    readonly property var twin: saving ? here.find(f => f.name === name.text.trim() && !f.dir) ?? null : null
    readonly property bool can: saving ? name.text.trim() !== "" && folder !== "recent" : mode === "folder" ? chosen !== null || folder !== "recent" : picked.length > 0 || chosen !== null
    function mark(row: var, index: int, keys: int): void {
        if (many && keys & Qt.ControlModifier && !row.dir) picked = picked.includes(row.path) ? picked.filter(p => p !== row.path) : [...picked, ...(picked.length || !chosen || chosen.dir || chosen === row ? [] : [chosen.path]), row.path];
        else if (many && keys & Qt.ShiftModifier && at >= 0) picked = rows.slice(Math.min(at, index), Math.max(at, index) + 1).filter(f => !f.dir).map(f => f.path);
        else { picked = []; if (saving && !row.dir) name.text = row.name; }
        if (!(keys & Qt.ShiftModifier)) at = index;
    }
    function enter(row: var): void { if (row.dir) go(row.path); else if (saving) { name.text = row.name; accept(); } else answer(picked.length ? picked : [row.path]); }
    function accept(): void {
        if (!can) return;
        if (saving) return answer([(folder === "/" ? "" : folder) + "/" + name.text.trim()]);
        if (mode === "folder") return answer([chosen?.path ?? folder]);
        if (picked.length) answer(picked); else enter(chosen);
    }
    function step(by: int): void { if (rows.length) { at = Math.max(0, Math.min(rows.length - 1, at + by)); view.positionViewAtIndex(at, ListView.Contain); } }
    function key(event: var): void {
        const ctrl = event.modifiers & Qt.ControlModifier, alt = event.modifiers & Qt.AltModifier;
        if (event.key === Qt.Key_Down) step(1);
        else if (event.key === Qt.Key_Up) { if (alt) up(); else step(-1); }
        else if (event.key === Qt.Key_PageDown) step(10);
        else if (event.key === Qt.Key_PageUp) step(-10);
        else if (event.key === Qt.Key_Left && alt) back();
        else if (event.key === Qt.Key_Escape) { if (typed) input.text = ""; else answer([]); }
        else if (event.key === Qt.Key_H && ctrl) Files.keep({ hidden: !Files.kept.hidden });
        else if (event.key === Qt.Key_L && ctrl) { input.forceActiveFocus(); input.text = (folder === "recent" ? Prefs.home : folder === "/" ? "" : folder) + "/"; }
        else if (event.key === Qt.Key_F && ctrl) { input.forceActiveFocus(); input.selectAll(); }
        else if (event.key === Qt.Key_N && ctrl) fresh.open();
        else return;
        event.accepted = true;
    }

    // ---- the places on the left

    property var places: [{ name: "Recent", path: "recent", icon: Icons.again }, { name: "Home", path: Prefs.home, icon: Icons.folder }]
    Process {
        running: true
        // Your own folders, the bookmarks of the file manager, and drives
        command: ["sh", "-c", 'for d in DOWNLOAD DOCUMENTS PICTURES VIDEOS MUSIC DESKTOP; do p=$(xdg-user-dir $d); [ -d "$p" ] && [ "$p" != "$HOME" ] && printf "place\\t%s\\n" "$p"; done; sed -n "s/^file:\\/\\///p" "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/bookmarks" 2>/dev/null | sed "s/^/mark\\t/"; findmnt -rno TARGET | grep -E "^/(media|run/media|mnt)/" | sed "s/^/drive\\t/"']
        stdout: StdioCollector {
            onStreamFinished: {
                const all = [...root.places];
                for (const l of text.split("\n").filter(Boolean)) {
                    const [kind, rest] = l.split("\t"), path = kind === "place" ? rest : kind === "mark" ? decodeURIComponent(rest.split(" ")[0]) : rest.replace(/\\x([0-9a-f]{2})/g, (_, h) => String.fromCharCode(parseInt(h, 16)));
                    if (!all.some(p => p.path === path)) all.push({ name: path.split("/").pop() || "/", path, icon: kind === "drive" ? Icons.disk : ({ Pictures: Icons.picture, Music: Icons.note, Videos: Icons.film, Downloads: Icons.fetch })[path.split("/").pop()] ?? Icons.folder });
                }
                root.places = all;
                if (root.folder === "recent") root.look();
            }
        }
    }
    Item {
        id: side
        width: 208
        height: parent.height
        ListView {
            anchors { fill: parent; margins: 14; topMargin: 16 }
            clip: true
            spacing: 2
            rebound: Settle {}
            model: root.places
            delegate: Rectangle {
                id: place
                required property var modelData
                readonly property bool on: root.folder === modelData.path
                visible: !(root.saving && modelData.path === "recent")
                width: ListView.view.width
                height: visible ? 38 : 0
                radius: Theme.r(13)
                color: on ? Theme.accent : spot.hovered ? Theme.raised : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; path: place.modelData.icon; size: 17; color: place.on ? Theme.ground : Theme.soft }
                Label { x: 40; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; text: place.modelData.name; strong: place.on; color: place.on ? Theme.ground : Theme.ink }
                HoverHandler { id: spot; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { root.go(place.modelData.path); input.forceActiveFocus(); } }
            }
        }
    }

    Item {
        id: body
        anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; rightMargin: 16 }

        // ---- the box

        Rectangle {
            id: box
            y: 16
            width: parent.width
            height: 48
            radius: Theme.r(16)
            color: Theme.card
            border { width: 1.5; color: input.activeFocus ? Theme.ink : Theme.raised; Behavior on color { ColorAnimation { duration: Theme.fast } } }
            Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; path: root.isPath ? Icons.folder : Icons.search; size: 18; color: Theme.soft }
            TextInput {
                id: input
                x: 46
                width: parent.width - 62
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                clip: true
                color: Theme.ink
                selectionColor: Theme.ink
                selectedTextColor: Theme.ground
                selectByMouse: true
                font { family: root.isPath ? Theme.mono : Theme.font; pixelSize: 16 }
                onTextChanged: root.typed = text
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Tab) {
                        event.accepted = true;
                        // The rest of the name, as far as there is only one
                        const all = root.isPath ? root.rows : [];
                        if (!all.length) return root.saving ? name.input.forceActiveFocus() : undefined;
                        let same = all[0].name;
                        for (const f of all) while (!f.name.toLowerCase().startsWith(same.toLowerCase())) same = same.slice(0, -1);
                        text = text.replace(/[^\/]*$/, "") + same + (all.length === 1 && all[0].dir ? "/" : "");
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        event.accepted = true;
                        if (root.picked.length) root.accept();
                        else if (root.isPath && text.endsWith("/")) root.go(root.shown);
                        else if (root.chosen) root.enter(root.chosen);
                        else if (root.isPath && root.saving && !text.endsWith("/")) { const last = text.split("/").pop(); root.go(root.shown); name.text = last; name.input.forceActiveFocus(); }
                        else if (!root.typed) root.accept();
                    } else if (event.key === Qt.Key_Backspace && !text) { event.accepted = true; root.up(); }
                    else if (event.key === Qt.Key_A && event.modifiers & Qt.ControlModifier && root.many && !text) { event.accepted = true; root.picked = root.rows.filter(f => !f.dir).map(f => f.path); }
                    else root.key(event);
                }
                Label { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Search, or type a path"; size: 16; color: Qt.alpha(Theme.ink, 0.5) }
            }
        }

        // ---- the way here

        Row {
            id: way
            y: 74
            height: 34
            spacing: 2
            readonly property var parts: {
                if (root.shown === "recent") return [["Recent", "recent"]];
                const home = root.shown === Prefs.home || root.shown.startsWith(Prefs.home + "/"), rest = (home ? root.shown.slice(Prefs.home.length) : root.shown).split("/").filter(Boolean);
                let at = home ? Prefs.home : "";
                const all = [[home ? "Home" : "System", home ? Prefs.home : "/"], ...rest.map(p => [p, at += "/" + p])];
                return all.length > 5 ? [all[0], ["…", all[all.length - 4][1]], ...all.slice(-3)] : all;
            }
            Repeater {
                model: way.parts
                Row {
                    id: part
                    required property var modelData
                    required property int index
                    height: 34
                    Icon { visible: part.index > 0; anchors.verticalCenter: parent.verticalCenter; path: Icons.more; size: 12; color: Theme.soft }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(180, bit.implicitWidth) + 18
                        height: 28
                        radius: Theme.r(10)
                        color: crumb.hovered ? Theme.raised : "transparent"
                        Label { id: bit; x: 9; width: Math.min(180, implicitWidth); anchors.verticalCenter: parent.verticalCenter; text: part.modelData[0]; size: 13; strong: part.index === way.parts.length - 1; color: part.index === way.parts.length - 1 ? Theme.ink : Theme.soft }
                        HoverHandler { id: crumb; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.go(part.modelData[1]) }
                    }
                }
            }
        }
        Row {
            anchors { right: parent.right; verticalCenter: way.verticalCenter }
            spacing: 6
            Pick { visible: root.folder !== "recent"; text: Files.kept.newest ? "Newest first" : "By name"; onTapped: Files.keep({ newest: !Files.kept.newest }) }
            Button { size: 32; icon: Icons.eye; on: Files.kept.hidden; onTapped: Files.keep({ hidden: !Files.kept.hidden }) }
            Button { visible: root.mode !== "open" && root.folder !== "recent"; size: 32; icon: Icons.plus; on: fresh.visible; onTapped: fresh.open() }
        }

        // ---- the files

        ListView {
            id: view
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: fresh.visible ? 164 : 116; bottom: foot.top; bottomMargin: 12 }
            clip: true
            rebound: Settle {}
            reuseItems: true
            opacity: root.late ? 0.4 : 1
            Fade on opacity {}
            readonly property bool glides: root.glides && Theme.pace > 0 && root.rows.length < 200
            add: Transition { enabled: view.glides; NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.t(160) } }
            remove: Transition { enabled: view.glides; NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(100) } }
            displaced: Transition { enabled: view.glides; NumberAnimation { property: "y"; duration: Theme.t(200); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Theme.t(100) } }
            move: Transition { enabled: view.glides; NumberAnimation { property: "y"; duration: Theme.t(200); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Theme.t(100) } }
            model: ScriptModel { values: root.rows; objectProp: "path" }
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool on: root.picked.length ? root.picked.includes(modelData.path) : root.at === index
                readonly property string end: modelData.dir ? "" : modelData.name.split(".").pop().toLowerCase()
                readonly property bool image: ["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp"].includes(end) && modelData.size < 3e7
                readonly property bool seen: image || /^(mp4|mkv|webm|mov|avi|pdf|epub|odt|docx)$/.test(end)
                // The small picture the file manager made of it, in the folder all desktops share. A photo itself is only read when
                // there is none: that takes a hundred times as long.
                readonly property string whole: seen ? "file://" + encodeURI(modelData.path).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
                readonly property string kept: seen ? Qt.md5(whole) + ".png" : ""
                readonly property string small: !seen ? "" : root.thumbs.has(kept) ? "file://" + Prefs.home + "/.cache/thumbnails/normal/" + kept : image ? whole : ""
                onSmallChanged: shot.source = small
                Component.onCompleted: shot.source = small
                width: ListView.view.width
                height: 46
                ListView.onReused: opacity = 1
                radius: Theme.r(14)
                color: on ? Theme.raised : over.hovered ? Theme.card : "transparent"
                Item {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    Icon { anchors.centerIn: parent; visible: !shot.source.toString() || shot.status !== Image.Ready; size: 18; color: row.modelData.dir ? Theme.ink : Theme.soft; path: row.modelData.dir ? Icons.folder : row.image ? Icons.picture : /^(mp3|flac|ogg|wav|m4a|opus)$/.test(row.end) ? Icons.note : /^(mp4|mkv|webm|mov|avi)$/.test(row.end) ? Icons.film : /^(zip|gz|xz|zst|7z|rar|tar|deb|appimage|iso)$/.test(row.end) ? Icons.box : Icons.page }
                    Image { id: shot; anchors.fill: parent; visible: row.seen; sourceSize: Qt.size(68, 68); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                }
                Label { id: called; x: 54; width: Math.min(implicitWidth, parent.width - x - (place.visible ? 330 : 190)); anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; elide: Text.ElideMiddle; strong: row.on }
                // Where it is, when it was found further down
                Label { id: place; readonly property string dir: row.modelData.path.slice(0, -row.modelData.name.length - 1); visible: dir !== root.listed; anchors { left: called.right; leftMargin: 12; right: weight.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: root.folder !== "recent" && dir.startsWith(root.folder + "/") ? dir.slice(root.folder.length + 1) : dir.replace(Prefs.home, "~"); elide: Text.ElideLeft; size: 12; color: Theme.soft }
                Label { id: weight; anchors { right: parent.right; rightMargin: 108; verticalCenter: parent.verticalCenter } text: row.modelData.dir ? "" : row.modelData.size >= 1e6 ? Disks.words(row.modelData.size) : Math.ceil(row.modelData.size / 1000) + " KB"; size: 12; color: Theme.soft }
                Label { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: { const d = new Date(row.modelData.time), now = new Date(); return d.toDateString() === now.toDateString() ? Prefs.clock(d) : Qt.formatDate(d, d.getFullYear() === now.getFullYear() ? "d MMM" : "d MMM yyyy"); } size: 12; color: Theme.soft }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: (point, button) => root.mark(row.modelData, row.index, point.modifiers); onDoubleTapped: root.enter(row.modelData) }
            }
        }
        Label { anchors.centerIn: view; visible: !root.rows.length && !list.running; text: root.typed && !root.typed.endsWith("/") ? "No results" : "Empty"; size: 15; color: Theme.soft }

        // A new folder, made where you are
        Field {
            id: fresh
            function open(): void { if (root.folder === "recent") return; text = ""; visible = true; input.forceActiveFocus(); }
            visible: false
            y: 114
            width: parent.width
            hint: "Name of the new folder"
            input.Keys.onEscapePressed: { visible = false; root.saving ? name.input.forceActiveFocus() : input.forceActiveFocus(); }
            onAccepted: if (text.trim() && !text.includes("/")) make.running = true
            Process { id: make; command: ["mkdir", "--", root.folder + "/" + fresh.text.trim()]; onExited: code => { fresh.visible = false; if (code === 0) root.go(root.folder + "/" + fresh.text.trim()); else root.look(); } }
        }

        // ---- what happens with it

        Item {
            id: foot
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 16 }
            height: 40
            Row {
                spacing: 6
                visible: !root.saving
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: (root.ask?.filters?.length ?? 0) > 1 ? root.ask.filters.slice(0, 4) : []
                    Pick { required property var modelData; required property int index; text: modelData.name.length > 24 ? modelData.name.slice(0, 22) + "…" : modelData.name; on: root.filter === index; onTapped: root.filter = index }
                }
            }
            Field {
                id: name
                visible: root.saving
                width: parent.width - does.width - 12
                hint: "File name"
                input.Keys.onUpPressed: root.step(-1)
                input.Keys.onDownPressed: root.step(1)
                input.Keys.onEscapePressed: root.answer([])
                onAccepted: root.accept()
            }
            Row {
                id: does
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 8
                component Do: Rectangle {
                    id: act
                    property string text
                    property bool main: false
                    signal tapped
                    width: Math.max(96, said.implicitWidth + 36)
                    height: 40
                    radius: Theme.r(16)
                    color: main ? root.twin ? Theme.alert : Theme.accent : on.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                    opacity: enabled ? 1 : 0.4
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Label { id: said; anchors.centerIn: parent; text: act.text; strong: true; color: act.main ? Theme.ground : Theme.ink }
                    HoverHandler { id: on; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: act.tapped() }
                }
                Do { text: "Cancel"; onTapped: root.answer([]) }
                Do {
                    main: true
                    enabled: root.can
                    text: root.twin ? "Replace" : root.picked.length > 1 ? "Open " + root.picked.length : root.ask?.accept || (root.saving ? "Save" : root.mode === "folder" ? "Choose" : root.chosen?.dir ? "Go in" : "Open")
                    onTapped: root.accept()
                }
            }
        }
    }
    Shortcut { sequence: "Escape"; enabled: root.typed === ""; onActivated: root.answer([]) }
}
