pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Every app from A to Z, with the ones you opened last on top. The launcher shows it until you type. Hold an app over another
// one, and both are in a folder. Folders come first, and one with a single app left is gone.
Item {
    id: root
    property var recent: []                 // ids, the latest first
    readonly property int columns: 7
    readonly property int tall: 100
    readonly property real cell: Math.floor((width - 54) / columns)
    signal opened(entry: var)

    readonly property var each: [...Apps.list].sort((a, b) => a.name.localeCompare(b.name))
    // { folder: its place in the setting, name, apps }
    readonly property var folders: Prefs.now.appFolders.map((f, i) => ({ folder: i, name: f.name, apps: f.apps.map(id => each.find(a => a.id === id)).filter(Boolean) })).filter(f => f.apps.length > 0)
    readonly property var apps: { const held = new Set([].concat(...folders.map(f => f.apps))); return [...folders, ...each.filter(a => !held.has(a))]; }
    readonly property var last: recent.map(id => each.find(a => a.id === id)).filter(Boolean).slice(0, columns)
    readonly property var letters: [...new Set(apps.filter(a => !a.apps).map(a => letter(a)))]
    function letter(app: var): string { if (app.apps) return ""; const l = app.name.charAt(0).toUpperCase(); return /[A-Z]/.test(l) ? l : "#"; }

    // The last ones and all of them count as one list.
    property int at: 0
    readonly property var chosen: open ? open.apps[inner] ?? null : at < last.length ? last[at] : apps[at - last.length] ?? null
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
        const own = last.length;
        let next = at + x;
        if (y) {
            if (at < own) next = y > 0 ? own + Math.min(at, apps.length - 1) : at;
            else if (at - own + y * columns < 0) next = own ? Math.min(at - own, own - 1) : at;
            else next = at + y * columns;
        }
        at = Math.max(0, Math.min(own + apps.length - 1, next));
        // Kept in sight
        const row = at < own ? 0 : list.y + Math.floor((at - own) / columns) * tall, top = at < own ? 0 : row - 12, bottom = row + tall + 12;
        if (top < view.contentY) glide(top); else if (bottom > view.contentY + view.height) glide(bottom - view.height);
    }
    function glide(to: real): void { slide.to = Math.max(0, Math.min(view.contentHeight - view.height, to)); slide.restart(); }
    NumberAnimation { id: slide; target: view; property: "contentY"; duration: Theme.t(200); easing.type: Easing.OutCubic }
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
        Rectangle { anchors { fill: parent; margins: 3 } radius: Theme.row(20); color: app.on || app.aimed ? Theme.raised : "transparent"; border { width: app.aimed ? 1.5 : 0; color: Theme.second } Behavior on color { ColorAnimation { duration: Theme.fast } } }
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
        const y = p.y + view.contentY - list.y, x = p.x - all.x, row = Math.floor(y / tall), column = Math.floor(x / cell);
        return y < 0 || p.y < 0 || p.y > height || column < 0 || column >= columns ? null : apps[row * columns + column] ?? null;
    }
    Flickable {
        id: view
        acceptedButtons: Qt.NoButton        // a mouse drags apps, and scrolls with its wheel
        enabled: !root.open
        opacity: root.open ? 0.25 : 1
        Fade on opacity {}
        anchors { fill: parent; rightMargin: 40 }
        contentHeight: all.height + 14
        clip: true
        rebound: Settle {}
        Column {
            id: all
            x: 10
            Label { visible: root.last.length > 0; leftPadding: 12; topPadding: 12; bottomPadding: 2; text: "Recent"; size: 12; color: Theme.soft }
            Row { Repeater { model: root.last; App { required property var modelData; required property int index; entry: modelData; place: index } } }
            Item { width: 1; height: 8 }
            Rectangle { visible: root.last.length > 0; x: 8; width: root.columns * root.cell - 16; height: 1; color: Theme.card; border { width: Theme.hair; color: Theme.line } }
            Item { width: 1; height: 8 }
            // Only what can be seen is made.
            Item {
                id: list
                width: root.columns * root.cell
                height: Math.ceil(root.apps.length / root.columns) * root.tall
                readonly property int first: Math.max(0, Math.floor((view.contentY - y) / root.tall)) * root.columns
                Repeater {
                    model: Math.min(root.apps.length, (Math.ceil(view.height / root.tall) + 1) * root.columns)
                    App {
                        required property int index
                        // The same few are used again and again, each for the next app of its place.
                        readonly property int count: (Math.ceil(view.height / root.tall) + 1) * root.columns
                        readonly property int number: index + Math.max(0, Math.ceil((list.first - index) / count)) * count
                        visible: number < root.apps.length
                        entry: root.apps[number] ?? null
                        place: root.last.length + number
                        x: number % root.columns * root.cell
                        y: Math.floor(number / root.columns) * root.tall
                    }
                }
            }
        }
    }
    // The letters there are. Those in sight are bright, and a click goes to one.
    Column {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        opacity: view.opacity
        enabled: view.enabled
        Repeater {
            model: root.letters
            Label {
                id: mark
                required property string modelData
                readonly property int from: root.apps.findIndex(a => root.letter(a) === modelData)
                readonly property int to: root.apps.length - 1 - [...root.apps].reverse().findIndex(a => root.letter(a) === modelData)

                readonly property bool seen: list.y + (Math.floor(to / root.columns) + 1) * root.tall - 20 > view.contentY && list.y + Math.floor(from / root.columns) * root.tall + 40 < view.contentY + view.height
                width: 24
                height: Math.min(20, (root.height - 30) / root.letters.length)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                size: 12
                strong: seen
                color: seen || over.hovered ? Theme.ink : Theme.soft
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { root.glide(list.y + Math.floor(mark.from / root.columns) * root.tall - 12); root.at = root.last.length + mark.from; } }
            }
        }
    }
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
            x: 16; y: 58
            width: parent.width - 32
            height: parent.height - y - 8
            acceptedButtons: Qt.NoButton
            contentHeight: inside.height
            clip: true
            Grid { id: inside; columns: 4; Repeater { model: card.it?.apps ?? []; App { required property var modelData; required property int index; entry: modelData; place: index; within: true } } }
        }
    }
    MouseArea { anchors.fill: parent; enabled: menu.on; acceptedButtons: Qt.AllButtons; onPressed: menu.on = false }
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
