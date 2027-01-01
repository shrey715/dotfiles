pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.desk
import qs.notches
import qs.parts
import qs.services
import qs.settings

// Arranging by dragging: the pieces of the top bar, the tiles of the desktop and the cards of the dashboard, each
// where it really is. What isn't used waits in the tray at the bottom.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "arrange" && Ui.screen === monitor
    readonly property string page: Ui.page          // bar, desktop, dashboard
    property bool ready: false
    signal gone()
    visible: on || board.opacity > 0
    onVisibleChanged: if (!visible) gone()
    // What was changed belongs to the preset in use, if you want.
    property string before: ""
    function layout(): string { return JSON.stringify(["deskTiles", "deskSize", "deskGlass", "barGlass"].map(k => Prefs.now[k])); }
    Component.onCompleted: { before = layout(); ready = true; }
    onOnChanged: if (!on && ready && before !== layout()) Qt.callLater(Flavors.offer)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "arrange"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // What is being carried, from the bar or out of the tray
    property string held: ""
    property point at
    function carry(kind: string, x: real, y: real): void {
        held = kind;
        at = Qt.point(x, y);
        if (page === "bar") strip.aim(x, y);
        if (page === "desktop") { const p = grid.mapFromItem(null, x, y); grid.held = kind; grid.aim = grid.under(p.x, p.y, kind); }
    }
    function put(): void {
        const kind = held;
        held = "";
        if (page === "bar") strip.put(kind);
        if (page === "desktop") { const to = grid.aim, inside = to.x >= 0 && to.y >= 0 && to.x < Tiles.columns && to.y < Tiles.rows; grid.held = ""; if (inside) Tiles.add(kind, to.x, to.y); }
    }

    // ---- the menus, with a right click

    readonly property var cardKinds: [["today", "Today", Icons.list], ["weather", "Weather", Icons.partly], ["system", "System", Icons.pulse], ["network", "Network", Icons.wifi], ["music", "Music", Icons.note]]
    function reset(): void { const names = ({ bar: ["barSides", "barTitle", "barMusic", "barOrder", "barHide"], desktop: ["deskTiles", "deskSize", "deskGlass"], dashboard: ["boardCards"] })[page]; for (const n of names) Prefs.set(n, Prefs.standard[n]); }
    function add(kind: string): void { if (page === "bar") strip.add(kind); else if (page === "desktop") Tiles.add(kind, 0, 0); else Prefs.set("boardCards", [...Prefs.now.boardCards, kind]); }
    readonly property var places: [["left", "left"], ["middle", "middle"], ["right", "right"]]
    function pieceMenu(kind: string, side: string, index: int, x: real, y: real): void {
        const last = Prefs.sides[side].length - 1;
        pop.show([
            index > 0 && { icon: Icons.back, text: "Move left", run: () => strip.shift(kind, side, index - 1) },
            index < last && { icon: Icons.more, text: "Move right", run: () => strip.shift(kind, side, index + 1) },
            last > 0 && "line",
            ...places.filter(p => p[0] !== side).map(p => ({ icon: p[0] === "left" ? Icons.back : p[0] === "right" ? Icons.more : Icons.even, text: "To the " + p[1] + " notch", run: () => strip.send(kind, p[0]) })),
            "line",
            kind === "clock" && { icon: Icons.hourglass, text: "Seconds", on: Prefs.now.barSeconds, run: () => Prefs.set("barSeconds", !Prefs.now.barSeconds) },
            { icon: Icons.cog, text: "Top bar settings", run: () => { Ui.close(); Prefs.visit("Top bar"); } },
            "line",
            { icon: Icons.close, text: "Remove", bad: true, run: () => strip.take(kind) }
        ], x, y);
    }
    function cardMenu(card: string, index: int, x: real, y: real): void {
        const list = cards.cards, name = cardKinds.find(c => c[0] === card)?.[1] ?? card;
        const go = to => { const next = list.filter(c => c !== card); next.splice(to, 0, card); Prefs.set("boardCards", next); };
        pop.show([
            index > 0 && { icon: Icons.back, text: "Move left", run: () => go(index - 1) },
            index < list.length - 1 && { icon: Icons.more, text: "Move right", run: () => go(index + 1) },
            list.length > 1 && "line",
            { icon: Icons.close, text: "Remove", bad: true, run: () => { const was = Prefs.now.boardCards; Prefs.set("boardCards", list.filter(c => c !== card)); Undo.offer(name + " removed", () => Prefs.set("boardCards", was), null); } }
        ], x, y);
    }
    function spareMenu(kind: string, x: real, y: real): void {
        pop.show(page === "bar" ? places.map(p => ({ icon: Icons.plus, text: "Add to the " + p[1] + " notch", run: () => strip.send(kind, p[0]) })) : [{ icon: Icons.plus, text: page === "desktop" ? "Add to desktop" : "Add to dashboard", run: () => add(kind) }], x, y);
    }
    // Where nothing is
    function emptyMenu(x: real, y: real): void {
        const left = chips.spare, p = grid.mapFromItem(null, x, y);
        const adds = left.map(s => ({ icon: s.icon || Icons.plus, text: s.name, run: () => { if (page !== "desktop") return add(s.kind); const at = grid.under(p.x, p.y, s.kind); Tiles.add(s.kind, Math.max(0, at.x), Math.max(0, at.y)); } }));
        pop.show([
            adds.length > 0 && { icon: Icons.plus, text: ({ bar: "Add to top bar", desktop: "Add widget", dashboard: "Add card" })[page], run: () => Qt.callLater(pop.show, adds, x, y) },
            page === "desktop" && { icon: Icons.picture, text: "Wallpaper", run: () => Ui.browse(0) },
            { icon: Icons.cog, text: ({ bar: "Top bar settings", desktop: "Widget settings", dashboard: "Settings" })[page], run: () => { Ui.close(); Prefs.visit(({ bar: "Top bar", desktop: "Widgets", dashboard: "" })[page]); } },
            "line",
            ...[["bar", "Edit top bar", Icons.window], ["desktop", "Edit desktop", Icons.grid], ["dashboard", "Edit dashboard", Icons.sliders]].filter(o => o[0] !== page).map(o => ({ icon: o[2], text: o[1], run: () => Ui.page = o[0] })),
            "line",
            { icon: Icons.again, text: "Reset", bad: true, run: () => reset() },
            { icon: Icons.check, text: "Done", run: () => Ui.close() }
        ], x, y);
    }

    Item {
        id: board
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.close()
        Keys.onPressed: event => { if (event.key === Qt.Key_Z && event.modifiers & Qt.ControlModifier) { Undo.take(); event.accepted = true; } }
        opacity: root.on && root.ready ? 1 : 0
        Fade on opacity {}
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.5 }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: mouse => { if (mouse.button === Qt.RightButton) root.emptyMenu(mouse.x, mouse.y); else Ui.close(); } }

        Loader { active: root.visible && root.page === "desktop"; sourceComponent: Item { Component.onCompleted: { Machine.watchers++; Disks.watchers++; Media.watchers++; } Component.onDestruction: { Machine.watchers--; Disks.watchers--; Media.watchers--; } } }
        TileGrid {
            id: grid
            visible: root.page === "desktop"
            arranging: true
            live: visible
            onAsked: (kind, x, y) => menu.open(kind, x, y)
        }
        ArrangeBar {
            id: strip
            visible: root.page === "bar"
            width: parent.width
            carried: root.held
            onLifted: (kind, x, y) => root.carry(kind, x, y)
            onPut_down: root.put()
            onAsked: (kind, side, index, x, y) => root.pieceMenu(kind, side, index, x, y)
        }

        // ---- the tray

        component Chip: Rectangle {
            id: chip
            property string kind
            property string name
            property string icon
            signal tapped
            width: words.implicitWidth + 52
            height: 40
            radius: Theme.row(14)
            opacity: root.held === kind ? 0.35 : 1
            color: over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; path: chip.icon; size: 17 }
            Label { id: words; x: 38; anchors.verticalCenter: parent.verticalCenter; text: chip.name; size: 13; strong: true }
            HoverHandler { id: over; cursorShape: Qt.OpenHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: chip.tapped() }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: point => { const p = chip.mapToItem(null, point.position.x, point.position.y); root.spareMenu(chip.kind, p.x, p.y); } }
            DragHandler {
                target: null
                cursorShape: Qt.ClosedHandCursor
                enabled: root.page !== "dashboard"
                onCentroidChanged: if (active) root.carry(chip.kind, centroid.scenePosition.x, centroid.scenePosition.y)
                onActiveChanged: if (!active && root.held) root.put()
            }
        }
        Notch {
            id: tray
            below: true
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
            bodyWidth: inside.width + 32
            // Out of the way while a tile is carried, and when you fold it
            property bool folded: false
            readonly property bool low: folded || root.page === "desktop" && grid.held !== "" && root.held === ""
            bodyHeight: low ? 66 : inside.height + 30
            corner: 38
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: mouse => { if (mouse.button !== Qt.RightButton) return; const p = mapToItem(null, mouse.x, mouse.y); root.emptyMenu(p.x, p.y); } }

            Column {
                id: inside
                x: 16; y: 16
                width: ({ bar: 1080, desktop: 560 })[root.page] ?? Math.max(760, cards.width)
                spacing: 12
                Item {
                    width: parent.width
                    height: 36
                    Row { x: 4; spacing: 6; Repeater { model: [["bar", "Top bar"], ["desktop", "Desktop"], ["dashboard", "Dashboard"]]; Pick { required property var modelData; height: 36; text: modelData[1]; on: root.page === modelData[0]; onClicked: Ui.page = modelData[0] } } }
                    Row {
                        anchors { right: parent.right; rightMargin: 4 }
                        spacing: 6
                        Back { height: 36; anchors.verticalCenter: parent.verticalCenter }
                        Button { size: 36; icon.name: tray.folded ? Icons.up : Icons.down; onClicked: tray.folded = !tray.folded }
                        Pick { height: 36; text: "Reset"; onClicked: root.reset() }
                        Pick { height: 36; text: "Done"; highlighted: true; onClicked: Ui.close() }
                    }
                }
                Rectangle {
                    visible: root.page === "desktop"
                    width: parent.width
                    height: 108
                    radius: Theme.r(26)
                    color: Theme.card; border { width: Theme.hair; color: Theme.line }
                    Column {
                        x: 10; y: 8; width: parent.width - 20
                        Level { wide: 340; name: "Size"; setting: "deskSize"; low: 0.6; high: 1.3; step: 0.05 }
                        Level { wide: 340; name: "Opacity"; setting: "deskGlass"; low: 0; high: 1; step: 0.05 }
                    }
                }
                Board { id: cards; visible: root.page === "dashboard" && root.on; quiet: true; onAsked: (card, index, x, y) => root.cardMenu(card, index, x, y) }
                Row {
                    spacing: 12
                    Rectangle {
                        width: root.page === "bar" ? 612 : inside.width
                        height: Math.max(root.page === "bar" ? 188 : 0, chips.height + 36)
                        visible: root.page !== "dashboard" || spare.length > 0
                        readonly property var spare: chips.spare
                        radius: Theme.r(26)
                        color: root.held && root.page === "bar" && !strip.gap ? Theme.raised : Theme.card
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Flow {
                            id: chips
                            readonly property var spare: root.page === "bar" ? strip.spare : root.page === "desktop" ? Tiles.spare.map(k => ({ kind: k, name: Tiles.kinds[k].name, icon: Tiles.kinds[k].icon }))
                                : root.cardKinds.filter(c => !Prefs.now.boardCards.includes(c[0])).map(c => ({ kind: c[0], name: c[1], icon: c[2] }))
                            x: 18; y: 18; width: parent.width - 30; spacing: 8
                            Repeater {
                                model: ScriptModel { values: chips.spare; objectProp: "kind" }
                                Chip {
                                    required property var modelData
                                    kind: modelData.kind; name: modelData.name; icon: modelData.icon
                                    // A click puts it where it usually is.
                                    onTapped: root.add(kind)
                                }
                            }
                        }
                    }
                    Rectangle {
                        visible: root.page === "bar"
                        width: 456; height: 142; radius: Theme.r(26)
                        color: Theme.card; border { width: Theme.hair; color: Theme.line }
                        Column {
                            x: 8; y: 6; width: parent.width - 16
                            Level { wide: 300; name: "Height"; setting: "barHeight"; low: 28; high: 48; step: 2 }
                            Level { wide: 300; name: "Opacity"; setting: "barGlass"; low: 0; high: 1; step: 0.05 }
                            Line { name: "Seconds"; Flip { setting: "barSeconds" } }
                        }
                    }
                }
            }
        }
        TileMenu { id: menu; arranging: true }
        // A click beside it only closes it, and not the editing.
        PopMenu { id: pop; modal: true; dim: false; onGone: board.forceActiveFocus() }
        // What is carried, under the pointer
        Loader {
            active: root.held !== ""
            x: root.at.x - width / 2
            y: root.at.y - height / 2
            sourceComponent: root.page === "bar" ? piece : tile
            Component { id: piece; ArrangePiece { kind: root.held; lifted: true } }
            Component { id: tile; Rectangle { width: name.implicitWidth + 56; height: 44; radius: Theme.r(22); color: Theme.ink; Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; path: Tiles.kinds[root.held]?.icon ?? ""; size: 17; color: Theme.ground } Label { id: name; x: 41; anchors.verticalCenter: parent.verticalCenter; text: Tiles.kinds[root.held]?.name ?? ""; strong: true; color: Theme.ground } } }
        }
    }
}
