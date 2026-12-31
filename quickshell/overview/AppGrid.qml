pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Every app, in groups by what it is for, with the ones you opened last on top. The launcher shows it until you type. What belongs to
// another app or only sets something up comes last. Hold an app over another one, and both are in a folder. A folder with a single app
// left is gone.
Item {
    id: root
    property var recent: []                 // ids, the latest first
    readonly property int columns: 6
    readonly property int tall: 100
    readonly property int side: 158             // of the names of the groups
    readonly property real cell: Math.floor((width - side - 22) / columns)
    signal opened(entry: var)

    readonly property var each: [...Apps.list].sort((a, b) => a.name.localeCompare(b.name))
    // { folder: its place in the setting, name, apps }
    readonly property var folders: Prefs.now.appFolders.map((f, i) => ({ folder: i, name: f.name, apps: f.apps.map(id => each.find(a => a.id === id)).filter(Boolean) })).filter(f => f.apps.length > 0)
    // What an app is for. The first group that fits its categories takes it.
    readonly property var kinds: [["Internet", ["Network", "WebBrowser", "Email", "InstantMessaging", "Chat"]], ["Development", ["Development", "IDE", "TextEditor", "TerminalEmulator"]], ["Sound and video", ["AudioVideo", "Audio", "Video", "Player"]], ["Pictures", ["Graphics", "Photography", "Viewer"]], ["Office", ["Office", "WordProcessor", "Calendar"]], ["Games", ["Game"]], ["Learning", ["Education", "Science"]], ["Tools", ["Utility", "System", "FileManager"]]]
    readonly property string rest_: "Setup and extras"
    // Preferences, small helpers and second versions of an app aren't what one looks for here.
    function extra(a: var): bool { return [...a.categories].some(c => ["Settings", "DesktopSettings", "HardwareSettings", "PackageManager"].includes(c)) || /\b(preferences|settings|configuration|setup|indicator|adapters?|manager settings|input method|console)\b|\(.*\)$/i.test(a.name); }
    function sort_(a: var): string { if (extra(a)) return rest_; const has = [...a.categories]; return kinds.find(k => k[1].some(c => has.includes(c)))?.[0] ?? "Tools"; }
    readonly property var groups: {
        const held = new Set([].concat(...folders.map(f => f.apps))), by = {};
        for (const a of each) if (!held.has(a)) { const g = sort_(a); if (!by[g]) by[g] = []; by[g].push(a); }
        const order = ["Internet", "Development", "Sound and video", "Pictures", "Office", "Games", "Learning", "Tools", rest_];
        return [...(last.length ? [{ name: "Recent", apps: last }] : []), ...(folders.length ? [{ name: "Folders", apps: folders }] : []), ...order.filter(n => by[n]).map(n => ({ name: n, apps: by[n] }))];
    }
    // As lines: the name of a group, or up to six apps. Each knows how far down it is.
    readonly property var lines: {
        const out = [];
        let y = 6, from = 0;
        for (const g of groups) {
            out.push({ y, high: 36, head: g.name, from });
            y += 36;
            for (let i = 0; i < g.apps.length; i += columns) { const some = g.apps.slice(i, i + columns); out.push({ y, high: tall, apps: some, from, group: g.name }); y += tall; from += some.length; }
            y += 10;
        }
        return out;
    }
    readonly property var apps: [].concat(...groups.map(g => g.apps))
    readonly property var last: recent.map(id => each.find(a => a.id === id)).filter(Boolean).slice(0, columns)

    property int at: 0
    readonly property var chosen: open ? open.apps[inner] ?? null : apps[at] ?? null
    function go(entry: var): void { if (entry?.apps) { inner = 0; folder_ = entry.folder; } else if (entry) opened(entry); }
    // Out of the folder that is open. It says whether there was one.
    function back(): bool { if (folder_ < 0) return false; folder_ = -1; return true; }

    // ---- folders

    property int folder_: -1
    readonly property var open: folders.find(f => f.folder === folder_) ?? null
    property int inner: 0                   // the app in it that is chosen
    function store(all: var): void { Prefs.set("appFolders", all.map(f => ({ name: f.name, apps: f.apps })).filter(f => f.apps.length > 1)); }
    // `what` is an app, and `to` an app or a folder
    function join(what: var, to: var): void {
        const all = Prefs.now.appFolders.map(f => ({ name: f.name, apps: f.apps.filter(id => id !== what.id) }));
        if (to?.apps) all[to.folder].apps.push(what.id);
        else if (to) all.push({ name: kind(what, to), apps: [to.id, what.id] });
        store(all);
    }
    // What both are, by what their entries in the list of apps say
    function kind(a: var, b: var): string {
        const names = { Game: "Games", Development: "Development", Office: "Office", Graphics: "Graphics", AudioVideo: "Media", Audio: "Media", Video: "Media", Network: "Internet", Settings: "Settings", Education: "Learning", Science: "Science", System: "System", Utility: "Tools" }, both = [...b.categories];
        return names[[...a.categories].find(c => c in names && both.includes(c))] ?? "Folder";
    }
    property var held: null                 // the app that is dragged, and what it is over
    property var over: null
    property point hand

    function move(x: int, y: int): void {
        if (open) { inner = Math.max(0, Math.min(open.apps.length - 1, inner + x + y * 4)); return; }
        const rows = lines.filter(l => l.apps), now = rows.findIndex(l => at >= l.from && at < l.from + l.apps.length), column = at - rows[Math.max(0, now)].from;
        if (y) { const to = rows[Math.max(0, Math.min(rows.length - 1, now + y))]; at = to.from + Math.min(column, to.apps.length - 1); }
        else at = Math.max(0, Math.min(apps.length - 1, at + x));
        // Kept in sight, with the name of its group
        const line = rows.find(l => at >= l.from && at < l.from + l.apps.length), top = line.y - 42, bottom = line.y + tall + 12;
        if (top < view.contentY) glide(top); else if (bottom > view.contentY + view.height) glide(bottom - view.height);
    }
    function glide(to: real): void { slide.to = Math.max(0, Math.min(view.contentHeight - view.height, to)); slide.restart(); }
    NumberAnimation { id: slide; target: view; property: "contentY"; duration: Theme.t(280); easing.type: Easing.OutQuint }
    // The pointer chooses once it moves, not because the window opened under it.
    property var rest: null
    function moved(at: point): bool { if (!rest) { rest = at; return false; } return Math.abs(at.x - rest.x) + Math.abs(at.y - rest.y) > 4; }

    component App: Item {
        id: app
        property var entry
        property int place
        property bool within: false          // a folder
        readonly property bool on: within ? root.inner === place : root.at === place
        readonly property bool aimed: root.held !== null && root.over === entry
        width: root.cell
        height: root.tall
        Rectangle { anchors { fill: parent; margins: 3 } radius: Theme.row(20); color: app.on || app.aimed ? Theme.raised : "transparent"; border { width: app.aimed ? 1.5 : 0; color: Theme.second } Behavior on color { ColorAnimation { duration: Theme.t(120) } } }
        opacity: root.held === entry && entry ? 0.3 : 1
        // A folder shows the first four in it.
        Rectangle {
            visible: !!app.entry?.apps
            anchors.horizontalCenter: parent.horizontalCenter
            y: 13; width: 50; height: 50
            radius: Theme.r(16)
            color: Theme.card
            border { width: 1; color: Theme.raised }
            Grid { anchors.centerIn: parent; columns: 2; spacing: 3; Repeater { model: app.entry?.apps?.slice(0, 4) ?? []; Image { required property var modelData; width: 18; height: 18; source: Apps.picture(modelData.icon); sourceSize: Qt.size(36, 36); asynchronous: true } } }
        }
        Image { id: picture; visible: !app.entry?.apps; anchors.horizontalCenter: parent.horizontalCenter; y: 13; width: 50; height: 50; source: Apps.picture(app.entry?.icon ?? ""); sourceSize: Qt.size(100, 100); asynchronous: true }
        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 71; width: Math.min(implicitWidth, parent.width - 14); text: app.entry?.name ?? ""; size: 12; color: app.on ? Theme.ink : Theme.soft }
        HoverHandler { cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered && root.moved(point.scenePosition)) { if (app.within) root.inner = app.place; else root.at = app.place; } }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(app.entry) }
        TapHandler { acceptedButtons: Qt.RightButton; enabled: !!app.entry && !app.entry.apps; onTapped: point => { const p = app.mapToItem(root, point.position.x, point.position.y); menu.of = app.entry; menu.x = Math.min(p.x, root.width - menu.width - 12); menu.y = Math.min(p.y, root.height - menu.height - 12); menu.on = true; } }
        DragHandler {
            enabled: !!app.entry && !app.entry.apps
            target: null
            dragThreshold: 10
            onActiveChanged: {
                if (active) { root.held = app.entry; return; }
                const what = root.held, to = root.over;
                root.held = root.over = null;
                if (!what) return;
                if (app.within) { if (!card.contains(card.mapFromItem(root, root.hand))) root.join(what, null); }
                else if (to && to !== what) root.join(what, to);
            }
            onCentroidChanged: if (active) { root.hand = app.mapToItem(root, centroid.position); root.over = app.within ? null : root.under(root.hand); }
        }
    }
    // Which of all apps is under a point
    function under(p: point): var {
        const y = p.y + view.contentY, line = lines.find(l => l.apps && y >= l.y && y < l.y + tall), column = Math.floor((p.x - view.x) / cell);
        return p.y < 0 || p.y > height || column < 0 ? null : line?.apps[column] ?? null;
    }
    Flickable {
        id: view
        Free { view: view }
        acceptedButtons: Qt.NoButton        // a mouse drags apps, and scrolls with its wheel
        enabled: !root.open
        opacity: root.open ? 0.25 : 1
        Fade on opacity {}
        x: root.side
        width: parent.width - x - 8
        height: parent.height
        contentHeight: (root.lines[root.lines.length - 1]?.y ?? 0) + root.tall + 16
        clip: true
        rebound: Settle {}
        // Only what can be seen is made. The same few lines are used again and again, each for the next one of its place.
        readonly property int first: { let i = root.lines.findIndex(l => l.y + l.high > contentY); return Math.max(0, i); }
        Repeater {
            id: pool
            model: Math.min(root.lines.length, Math.ceil(view.height / 60) + 3)
            Item {
                id: line
                required property int index
                readonly property int number: index + Math.max(0, Math.ceil((view.first - index) / pool.count)) * pool.count
                readonly property var it: root.lines[number] ?? null
                visible: it !== null
                y: it?.y ?? 0
                width: view.width
                height: it?.high ?? 0
                Label { visible: !!line.it?.head; x: 12; anchors { bottom: parent.bottom; bottomMargin: 6 } text: line.it?.head ?? ""; size: 13; strong: true }
                Rectangle { visible: !!line.it?.head && line.number > 0; x: 12; y: -2; width: parent.width - 32; height: 1; color: Theme.raised }
                Row {
                    visible: !line.it?.head
                    Repeater { model: root.columns; App { required property int index; visible: !!entry; entry: line.it?.apps?.[index] ?? null; place: (line.it?.from ?? 0) + index } }
                }
            }
        }
    }
    // The groups. The one in sight is marked, and a click goes to one.
    Column {
        id: names
        x: 12; y: 12
        opacity: view.opacity
        enabled: view.enabled
        spacing: 1
        readonly property var heads: root.lines.filter(l => l.head)
        readonly property int now: { let i = 0; const low = view.contentY + 60, end = view.contentY >= view.contentHeight - view.height - 2 && view.contentHeight > view.height; if (end) return heads.length - 1; heads.forEach((h, n) => { if (h.y <= low) i = n; }); return i; }
        Repeater {
            model: ScriptModel { values: names.heads.map(h => h.head) }
            Item {
                id: mark
                required property string modelData
                required property int index
                width: root.side - 18
                height: 34
                Label { x: 24; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28; text: mark.modelData; size: 13; strong: names.now === mark.index; color: names.now === mark.index || over.hovered ? Theme.ink : Theme.soft; Behavior on color { ColorAnimation { duration: Theme.fast } } }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { const h = names.heads[mark.index]; root.glide(h.y - 6); root.at = h.from; } }
            }
        }
    }
    Rectangle { x: 20; y: names.y + names.now * 35 + 14; width: 6; height: 6; radius: 3; color: Theme.second; opacity: view.opacity; Glide on y {} }
    // The folder that is open
    MouseArea { anchors.fill: parent; enabled: root.open !== null; onPressed: { name.keep(); root.back(); } }
    Rectangle {
        id: card
        property var it: null               // it stays while it fades out
        Connections { target: root; function onOpenChanged(): void { if (root.open) card.it = root.open; } }
        anchors.centerIn: parent
        width: 4 * root.cell + 32
        height: 64 + Math.min(4, Math.ceil((it?.apps.length ?? 1) / 4)) * root.tall + 12
        radius: Theme.r(28)
        color: Theme.ground
        border { width: Theme.hair || 1; color: Theme.hair ? Theme.line : Theme.raised }
        opacity: root.open ? 1 : 0
        visible: opacity > 0
        enabled: root.open !== null
        scale: root.open ? 1 : 0.92
        Fade on opacity {}
        Glide on scale {}
        MouseArea { anchors.fill: parent }
        TextInput {
            id: name
            function keep(): void { const f = root.open; if (f && text.trim() && text.trim() !== f.name) Prefs.set("appFolders", Prefs.now.appFolders.map((o, i) => i === f.folder ? { name: text.trim().slice(0, 24), apps: o.apps } : o)); }
            x: 26; y: 20
            width: parent.width - 52
            text: card.it?.name ?? ""
            clip: true
            color: Theme.ink
            selectionColor: Theme.ink
            selectedTextColor: Theme.ground
            font { family: Theme.font; pixelSize: 17; weight: Font.DemiBold }
            onAccepted: { keep(); focus = false; root.renamed(); }
            Keys.onEscapePressed: { text = card.it?.name ?? ""; focus = false; root.renamed(); }
        }
        Flickable {
            id: within_
            Free { view: within_ }
            x: 16; y: 58
            width: parent.width - 32
            height: parent.height - y - 8
            acceptedButtons: Qt.NoButton
            contentHeight: inside.height
            clip: true
            Grid { id: inside; columns: 4; Repeater { model: card.it?.apps ?? []; App { required property var modelData; required property int index; entry: modelData; place: index; within: true } } }
        }
    }
    MouseArea { anchors.fill: parent; visible: menu.on; acceptedButtons: Qt.AllButtons; onPressed: menu.on = false }
    Rectangle {
        id: menu
        property var of: null
        property bool on: false
        width: 220
        height: choices.height + 16
        radius: Theme.r(20)
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        opacity: on ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}
        Menu {
            id: choices
            x: 8; y: 8
            width: parent.width - 16
            onRan: menu.on = false
            readonly property bool pinned: Order.apps.includes(menu.of?.id ?? "")
            rows: [
                { icon: Icons.window, text: "Open", run: () => root.go(menu.of) },
                { icon: Icons.pin, text: pinned ? "Remove from dock" : "Add to dock", run: () => pinned ? Order.unpin(menu.of.id) : Order.pin(menu.of.id, -1) },
                { icon: Icons.eye, text: "Hide from launcher", run: () => Apps.hide(menu.of) }
            ]
        }
    }
    signal renamed                          // the keyboard goes back to the launcher
    // The app in your hand
    Image { visible: root.held !== null; x: root.hand.x - 28; y: root.hand.y - 28; width: 56; height: 56; source: root.held ? Apps.picture(root.held.icon) : ""; sourceSize: Qt.size(112, 112) }
}
