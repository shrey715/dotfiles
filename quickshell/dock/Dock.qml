pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.overview
import qs.parts
import qs.services

// A notch that rises from the bottom edge. It hides while windows need the room, and comes back when the
// pointer touches the edge. Click opens an app or goes to its windows, a right click has everything else, and an
// open app can be dragged among the pinned ones to pin it.
PanelWindow {
    id: root
    readonly property var apps: Order.apps
    // Which app is being dragged, and where it would land.
    property int from: -1
    property int to: -1
    property bool dropping: false
    // Pulled out of the dock, an app opens where you let go (hypr/carry.lua).
    property bool out: false
    function carry(app: var, point: point): void {
        const now = Prefs.now.dockCarry && point.y < root.height - body.height - 26;
        if (now !== out) {
            out = now;
            // One of its windows that isn't here comes along. With all of them here, a new one opens.
            const there = app.mine.find(w => Tasks.away(w)) ?? (app.mine.some(w => Tasks.of(w)?.workspace === Hyprland.monitorFor(screen)?.activeWorkspace) ? null : app.mine[0] ?? null);
            app.coming = there;
            Tasks.lua(now ? `require("carry").start(${there ? `"${Tasks.address(Tasks.of(there))}"` : ""})` : `require("carry").stop()`);
        }
        Ui.carry = now ? { icon: Apps.picture(app.entry.icon), x: (screen.width - root.width) / 2 + point.x, y: screen.height - root.height + point.y, screen: screen.name } : null;
    }
    function release(app: var): void {
        out = false;
        Ui.carry = null;
        const names = [app.entry.id, app.entry.startupClass, app.entry.name].filter(Boolean);
        Tasks.lua(`require("carry").drop({ ${names.map(Compositor.q).join(", ")} })`);
        if (!app.coming) { opening.entry = app.entry; opening.restart(); }
    }
    // Once Hyprland knows where the window goes
    Timer { id: opening; property var entry; interval: 90; onTriggered: Launch.entry(entry, null) }
    Timer { id: dropped; interval: 60; onTriggered: root.dropping = false }
    readonly property int step: size + row.spacing

    // Reading the list first makes this run again once the apps have been found.
    readonly property var pinned: DesktopEntries.applications.values.length ? apps.map(id => DesktopEntries.byId(id)).filter(Boolean) : []
    readonly property var windows: ToplevelManager.toplevels.values.filter(w => !Prefs.now.dockHere || Tasks.away(w) || Tasks.of(w)?.workspace === Hyprland.monitorFor(screen)?.activeWorkspace)
    // Open apps that aren't in the list go after it.
    readonly property var others: {
        const found = [];
        if (!Prefs.now.dockOthers) return found;
        for (const w of windows) {
            const entry = Apps.owner(w);
            if (entry && !entry.noDisplay && !pinned.includes(entry) && !found.includes(entry)) found.push(entry);
        }
        return found;
    }
    property bool shown: !(Ui.open === "arrange" && Ui.screen === screen.name) && (!Hide.now(Hide.dock(screen), screen) || near.hovered || late.running || from >= 0 || card !== "" || board)
    readonly property int size: Prefs.now.dockSize
    readonly property int rise: Math.max(0, grown - size - 11)      // how far the icon under the pointer looks out of the dock
    readonly property int grown: Prefs.now.dockGrow ? Math.round(size * 1.32) : size

    // The dashboard: the dock grows into it.
    readonly property bool board: Ui.open === "board" && Ui.screen === screen.name
    onBoardChanged: if (board) closeCard()
    HyprlandFocusGrab { active: root.board; windows: [root]; onCleared: if (root.board) Ui.close() }

    // The card above an icon: its menu, or a look at its windows.
    property string card: ""         // menu or look
    property var about: null         // the app it belongs to
    property real spot: 0            // the middle of its icon, from the middle of the dock: the window grows for a card, and that stays
    readonly property var aboutWindows: about ? windows.filter(w => Apps.owner(w) === about) : []
    function openCard(kind: string, entry: var, x: real): void { about = entry; spot = x; card = kind; }
    property int over: 0             // icons under the pointer
    property real clicked: 0         // when. Hyprland lets the pointer in again after that, and it is no reason for a preview
    function closeCard(): void { card = ""; }
    onAboutWindowsChanged: if (card === "look" && !aboutWindows.length) closeCard()
    // Not before the button that opened the menu is up again, or it couldn't be moved to a row and let go there. From then on the
    // menu holds the pointer: without that, a press in it goes on to the window below.
    property bool holding: false
    function hold(): void { holding = card === "menu" && (holding || !Ui.down); }
    onCardChanged: hold()
    Connections { target: Ui; function onDownChanged(): void { root.hold(); } }
    HyprlandFocusGrab { active: root.holding; windows: [root]; onCleared: root.closeCard() }
    Shortcut { sequence: "Escape"; onActivated: { root.closeCard(); if (root.board) Ui.close(); } }

    anchors.bottom: true
    exclusionMode: ExclusionMode.Ignore
    // Always with room for the dashboard and the cards. A window that grows upwards is shown for a moment with its old
    // picture at its new top, so the dock would jump. Clicks go through whatever isn't in the mask.
    readonly property int wide: Math.min(screen.width, Math.max(row.implicitWidth + 200, 1446))
    implicitWidth: wide
    implicitHeight: Math.min(screen.height - 60, 760)
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "dock"

    mask: Region {
        Region { item: strip }
        Region { item: root.shown ? body : null }
        Region { item: root.card ? sheet : null }
        Region { item: root.card === "look" ? bridge : null }
    }
    Item { id: strip; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: body.width; height: 3 }

    Item {
        anchors.fill: parent
        HoverHandler { id: near; onHoveredChanged: if (!hovered) { late.restart(); if (root.card === "look") root.closeCard(); } }

        // The gap between an icon and its card, so the pointer can cross it.
        Item { id: bridge; anchors { bottom: body.top; horizontalCenter: sheet.horizontalCenter } width: sheet.width; height: root.rise + 18 }
        Rectangle {
            id: sheet
            readonly property Item inside: root.card === "menu" ? menu.item : look.item
            property real tall: inside?.height ?? 0
            property real broad: inside?.width ?? 0
            readonly property real most: (root.wide - width) / 2 - 8
            property real aside: Math.max(-most, Math.min(most, root.spot))
            anchors { bottom: body.top; bottomMargin: root.rise + 8; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: aside }
            width: broad + 20
            height: tall + 20
            radius: Theme.r(24)
            color: Theme.ground
            border { width: 1; color: Theme.raised }
            opacity: root.card ? 1 : 0
            visible: opacity > 0
            // Out of its icon
            property real size: root.card ? 1 : 0.88
            transform: Scale { origin.x: sheet.width / 2 + root.spot - sheet.aside; origin.y: sheet.height; xScale: sheet.size; yScale: sheet.size }
            Fade on opacity {}
            Glide on size { shrink: 0.14 }
            Glide on aside { enabled: root.card !== "" }
            Glide on width { enabled: root.card !== "" }
            clip: true
            Loader { id: menu; x: 10; y: 10; active: root.card === "menu" || sheet.visible && !look.active; sourceComponent: AppMenu { entry: root.about; windows: root.aboutWindows; onDone: root.closeCard() } }
            Loader { id: look; x: 10; y: 10; active: root.card === "look"; sourceComponent: Previews { entry: root.about; windows: root.aboutWindows; onDone: root.closeCard() } }
        }
        Timer { id: late; interval: Prefs.now.dockStay * 1000 }

        Notch {
            id: body
            below: true
            anchors.horizontalCenter: parent.horizontalCenter
            // Only hiding moves it. The window growing for a card must not.
            property real away: root.shown ? 0 : height + 4
            y: parent.height - height + away
            bodyWidth: root.board ? Math.max(row.implicitWidth + 260, glance.wide + 32) : row.implicitWidth + 28
            bodyHeight: root.size + 24 + (root.board ? glance.tall + 18 : 0)
            corner: root.board ? 38 : 24
            TapHandler { acceptedButtons: Qt.LeftButton; onTapped: if (!root.over && !root.board) Ui.toggle("board", root.screen.name) }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: if (!root.over) { root.closeCard(); Prefs.visit("Dock"); } }
            Glide on away { time: 0.26 }
            Loader {
                id: glance
                // Known before it is made, so the dock can grow while it is
                readonly property real wide: item?.width ?? 1326
                readonly property real tall: 236 * scale
                scale: Math.min(1, (root.screen.width - 100) / wide)
                transformOrigin: Item.Top
                anchors.horizontalCenter: parent.horizontalCenter
                // It stays where it is, and the dock grows around it.
                y: body.height - root.size - 24 - tall - 2
                active: root.board || opacity > 0
                asynchronous: true
                opacity: root.board && status === Loader.Ready ? 1 : 0
                Fade on opacity { come: 220 }
                sourceComponent: Board {}
            }
        }
        Row {
            visible: opacity > 0
            opacity: root.board && body.width > glance.wide * glance.scale * 0.96 ? 1 : 0
            Fade on opacity {}
            anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: glance.wide * glance.scale / 2 - 8 - width / 2; bottom: body.bottom; bottomMargin: (root.size + 24 - 40) / 2 }
            spacing: 6
            Button { size: 40; icon: Icons.sliders; filled: true; onTapped: Ui.arrange("dashboard", root.screen.name) }
            Button { size: 40; icon: Icons.cog; filled: true; onTapped: { Ui.close(); Prefs.shown = true; } }
        }
        Row {
            id: row
            anchors { bottom: body.bottom; bottomMargin: 13; horizontalCenter: parent.horizontalCenter }
            height: root.grown
            spacing: 8
            move: Transition { enabled: !root.dropping; NumberAnimation { property: "x"; duration: Theme.t(260); easing.type: Easing.OutCubic } }
            add: Transition { NumberAnimation { properties: "opacity,scale"; from: 0; to: 1; duration: Theme.t(260); easing.type: Easing.OutCubic } }

            Repeater {
                model: ScriptModel { values: [...root.pinned, ...(root.others.length ? ["line"] : []), ...root.others] }

                Item {
                    id: app
                    required property var modelData
                    required property int index
                    readonly property var entry: modelData === "line" ? null : modelData
                    readonly property var mine: entry ? root.windows.filter(w => Apps.owner(w) === entry) : []
                    readonly property bool active: mine.some(Tasks.inside)

                    anchors.bottom: parent.bottom
                    width: entry ? root.size : 10
                    height: root.size
                    z: root.from === index ? 1 : 0

                    // While one app is dragged, the others make room.
                    readonly property real aside: root.from < 0 || root.from === index ? 0 : root.from < index && index <= root.to ? -root.step : root.to <= index && index < root.from ? root.step : 0
                    transform: Translate {
                        x: root.from === app.index ? root.out ? 0 : drag.activeTranslation.x : app.aside + app.rest
                        Glide on x { enabled: root.from >= 0 && root.from !== app.index }
                    }
                    property real rest: 0   // how far a dropped icon still has to go
                    NumberAnimation { id: settle; target: app; property: "rest"; to: 0; duration: Theme.t(220); easing.type: Easing.OutCubic }
                    property real pulled: 0
                    property var coming: null       // its window that comes along when it is pulled out
                    opacity: root.out && root.from === index ? 0.35 : 1
                    DragHandler {
                        id: drag
                        enabled: app.entry !== null
                        target: null
                        onActiveChanged: {
                            if (active) { root.closeCard(); root.from = root.to = app.index; return; }
                            if (root.out) { root.release(app); root.dropping = true; dropped.restart(); root.from = root.to = -1; return; }
                            const [from, to] = [root.from, root.to];
                            root.dropping = true;
                            dropped.restart();
                            app.rest = app.pulled - (to - from) * root.step;
                            root.from = root.to = -1;
                            const last = root.pinned.length;
                            // An open app that lands among the pinned ones is pinned there.
                            if (from >= last) { if (to < last) Order.pin(app.entry.id, to); app.rest = 0; }
                            else if (from >= 0 && from !== to) Order.move(from, to);
                            settle.restart();
                        }
                        onActiveTranslationChanged: if (active) { root.carry(app, centroid.scenePosition); app.pulled = root.out ? 0 : activeTranslation.x; root.to = root.out ? app.index : Math.max(0, Math.min(app.index < root.pinned.length ? root.pinned.length - 1 : app.index, app.index + Math.round(activeTranslation.x / root.step))); }
                    }

                    Rectangle { visible: !app.entry; anchors.centerIn: parent; width: 2; height: 26; radius: 1; color: Theme.raised }

                    IconImage {
                        id: picture
                        visible: app.entry !== null
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        implicitSize: root.size
                        scale: hover.hovered ? root.grown / root.size : 1
                        transformOrigin: Item.Bottom
                        source: app.entry ? Apps.picture(app.entry.icon) : ""
                        Glide on scale { bounce: 0.25 }
                    }
                    SequentialAnimation {
                        id: hop
                        NumberAnimation { target: picture; property: "anchors.bottomMargin"; to: 14; duration: Theme.t(140); easing.type: Easing.OutQuad }
                        NumberAnimation { target: picture; property: "anchors.bottomMargin"; to: 0; duration: Theme.t(320); easing.type: Easing.OutBounce }
                    }
                    // How many notifications wait, and that something is downloaded
                    Rectangle {
                        id: badge
                        readonly property int count: Prefs.now.dockCount ? Unread.of(app.entry) : 0
                        property int last: 1
                        onCountChanged: if (count) last = count
                        anchors { horizontalCenter: picture.right; horizontalCenterOffset: -5; verticalCenter: picture.top; verticalCenterOffset: 5 - (picture.scale - 1) * root.size }
                        width: Math.max(18, said.implicitWidth + 10)
                        height: 18
                        radius: 9
                        color: Theme.second
                        border { width: 2; color: Theme.ground }
                        scale: count ? 1 : 0
                        visible: scale > 0
                        Glide on scale { bounce: 0.25 }
                        Label { id: said; anchors.centerIn: parent; text: badge.last > 9 ? "9+" : badge.last; size: 10; strong: true; color: Theme.over(Theme.second) }
                    }
                    Rectangle {
                        id: load
                        readonly property var files: Prefs.now.dockFetch ? Fetching.of(app.entry) : []
                        readonly property real part: Fetching.part(files)
                        readonly property bool known: part >= 0
                        readonly property bool still: files.length > 0 && files.every(f => f.paused ?? false)
                        property int step: 0
                        anchors { horizontalCenter: picture.right; horizontalCenterOffset: -6; verticalCenter: picture.bottom; verticalCenterOffset: -6 }
                        width: known ? 28 : 22
                        height: width
                        radius: width / 2
                        color: Theme.ground
                        scale: files.length ? 1 : 0
                        visible: scale > 0
                        Glide on scale {}
                        Timer { interval: 110; repeat: true; running: load.files.length > 0 && !load.known && !load.still; onTriggered: load.step = (load.step + 1) % 8 }
                        DotRing { visible: load.known; anchors.fill: parent; anchors.margins: 2; count: 16; dot: 2.5; value: Math.max(0, load.part); color: load.still ? Theme.soft : Theme.ink; last: load.still ? Theme.soft : Theme.second; Label { anchors.centerIn: parent; text: Math.floor(Math.max(0, load.part) * 100); size: 9; strong: true } }
                        Repeater { model: load.known ? 0 : 8; Rectangle { required property int index; readonly property real turn: index / 8 * 2 * Math.PI; x: 11 + Math.sin(turn) * 7 - 1.5; y: 11 - Math.cos(turn) * 7 - 1.5; width: 3; height: 3; radius: 1.5; color: Theme.ink; opacity: [1, 0.7, 0.45, 0.25][(load.step - index + 8) % 8] ?? 0.15 } }
                    }
                    Connections { target: Fetching; enabled: Prefs.now.dockFetch; function onFinished(id: string): void { if (id === app.entry?.id) hop.restart(); } }
                    // One mark for each window, up to three. The app you are in has a long one.
                    Row {
                        anchors { top: parent.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
                        spacing: 3
                        Repeater {
                            model: Math.min(3, app.mine.length)
                            Rectangle {
                                required property int index
                                width: app.active && index === 0 ? 14 : 4
                                height: 4
                                radius: 2
                                color: app.active ? Theme.second : Theme.soft
                                opacity: app.mine[index] && Tasks.away(app.mine[index]) ? 0.45 : 1
                                Glide on width {}
                            }
                        }
                    }
                    Rectangle {
                        visible: opacity > 0
                        opacity: hover.hovered && app.entry && !root.card ? 1 : 0
                        anchors { bottom: parent.top; bottomMargin: root.grown - root.size + 8; horizontalCenter: parent.horizontalCenter }
                        width: name.implicitWidth + 22
                        height: 28
                        radius: Theme.r(10)
                        color: Theme.ground
                        Fade on opacity {}
                        Label { id: name; anchors.centerIn: parent; text: (app.entry?.name ?? "") + (load.files.length ? "  " + (load.files.length > 1 ? load.files.length + " downloads" : load.known ? load.files[0].name : Disks.words(load.files[0].size)) + (load.still ? "  Paused" : load.known ? "  " + (load.files.reduce((a, f) => a + f.speed, 0) / 1e6).toFixed(1) + " MB/s" : "") : ""); size: 13 }
                    }
                    readonly property real middle: app.x + app.width / 2 - row.width / 2
                    HoverHandler {
                        id: hover
                        enabled: app.entry !== null
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: {
                            root.over += hovered ? 1 : -1;
                            if (!hovered) { peek.stop(); return; }
                            if (root.card === "look" && app.entry !== root.about) { if (app.mine.length) root.openCard("look", app.entry, app.middle); else root.closeCard(); }
                            else if (!root.card && app.mine.length && Prefs.now.dockPreviews && Date.now() - root.clicked > 500) peek.restart();
                        }
                    }
                    Timer { id: peek; interval: 420; onTriggered: if (hover.hovered && !root.card && root.from < 0) root.openCard("look", app.entry, app.middle) }
                    WheelHandler { onWheel: event => { if (!app.mine.length) return; const at = Math.max(0, app.mine.findIndex(Tasks.inside)); Tasks.show(app.mine[(at + (event.angleDelta.y < 0 ? 1 : app.mine.length - 1)) % app.mine.length]); } }
                    TapHandler { acceptedButtons: Qt.RightButton; onPressedChanged: if (pressed && app.entry) { peek.stop(); if (root.card === "menu" && root.about === app.entry) root.closeCard(); else root.openCard("menu", app.entry, app.middle); } }
                    TapHandler {
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onTapped: (point, button) => {
                            if (!app.entry) return;
                            root.clicked = Date.now();
                            peek.stop();
                            root.closeCard();
                            const at = app.mine.findIndex(Tasks.inside), middle = button === Qt.MiddleButton ? Prefs.now.dockMiddle : "";
                            if (middle === "close") { app.mine[Math.max(0, at)]?.close(); return; }
                            if (middle === "minimize") { for (const w of app.mine) if (!Tasks.away(w)) Tasks.minimize(w); return; }
                            if (middle || !app.mine.length) { hop.restart(); Launch.entry(app.entry, null); return; }
                            if (at < 0 || app.mine.length > 1) { Tasks.show(app.mine[(at + 1) % app.mine.length]); return; }
                            if (Prefs.now.dockClick === "minimize") Tasks.minimize(app.mine[0]);
                        }
                    }
                }
            }
        }
    }
    PressWatch {}
}
