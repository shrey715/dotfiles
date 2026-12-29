pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// Two levels. First every workspace, with live pictures of its windows. A click goes into one and spreads
// its windows out. A click on a window goes to it. Escape goes one level back up. The second level also opens by itself
// for the workspace you are on: then its windows fly from where they are, and Escape closes it. Typing finds windows on
// every workspace, and the last cell is for a new one.
// All of it hangs on `part`: at 0 it looks like the workspace you are on, at 1 it is open, and three fingers can hold it
// anywhere between.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "overview" && Ui.screen === monitor
    property bool alive: false             // while it can be seen
    property string inside: ""             // the workspace whose windows are spread out
    property int at: 0                     // chosen with the keys

    readonly property var all: Hyprland.workspaces.values.filter(w => !w.name.startsWith("special") && w.monitor?.name === monitor)
    property var spaces: []                // while it closes they stay the way they were, because one may come or go then
    onAllChanged: if (on) spaces = all
    readonly property var space: spaces.find(w => w.name === inside) ?? null
    property string typed: ""
    readonly property bool deep: inside !== "" || typed !== ""       // the second level, with windows
    readonly property var windows: typed ? found : ordered(space)
    readonly property var found: {
        const words = shownTyped.toLowerCase().split(" ").filter(Boolean);
        if (!words.length) return [];
        const says = w => (w.title + " " + (w.lastIpcObject?.class ?? "") + " " + (Apps.entry(w.lastIpcObject?.class ?? "")?.name ?? "")).toLowerCase();
        return Hyprland.toplevels.values.filter(w => w.lastIpcObject?.size && w.wayland && (!w.workspace?.name.startsWith("special") || w.workspace.name === "special:minimized") && words.every(x => says(w).includes(x))).slice(0, 12);
    }
    // The first number that no workspace has
    readonly property string fresh: { const all = Hyprland.workspaces.values.map(w => w.id); let n = 1; while (all.includes(n)) n++; return String(n); }
    // The way they lie on the screen, row by row, so that none has to cross another when they spread out
    function ordered(space: var): var {
        const all = (space?.toplevels.values ?? []).filter(w => w.lastIpcObject?.size), across = Math.max(1, Math.ceil(Math.sqrt(all.length)));
        const middle = (w, i) => w.lastIpcObject.at[i] + w.lastIpcObject.size[i] / 2, rows = [];
        all.sort((a, b) => middle(a, 1) - middle(b, 1) || middle(a, 0) - middle(b, 0));
        while (all.length) rows.push(...all.splice(0, across).sort((a, b) => middle(a, 0) - middle(b, 0)));
        return rows;
    }

    visible: alive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "overview"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property real part: on && ready ? Ui.pull >= 0 ? Ui.pull : 1 : 0
    Glide on part { id: fly; enabled: !Ui.pulling; time: Ui.keyed ? 0.2 : 0.27; bounce: root.thrown ? 0.15 : 0 }
    property bool thrown: false            // open, with speed
    Connections { target: Ui; function onReleased(speed: real): void { if (root.on) { fly.push = speed; root.thrown = speed > 2; } } }
    onPartChanged: if (!on && part <= 0) alive = false
    onOnChanged: {
        thrown = false;
        if (!on) { if (part <= 0) alive = false; return; }
        Hyprland.refreshToplevels();
        start();
    }
    // It covers the windows with their own pictures, so it waits until it has them.
    property bool ready: false
    property var got: ({})
    function arrived(window: var, spread: bool): void {
        if (ready || !window || spread !== direct) return;
        got[window.address] = true;
        if ((spaces[homeAt]?.toplevels.values ?? []).every(w => got[w.address] || !w.lastIpcObject?.size)) ready = true;
    }
    Timer { id: patience; interval: 120; onTriggered: root.ready = true }
    // The workspace it grows out of, and goes back into
    property string home: ""
    readonly property int homeAt: spaces.findIndex(w => w.name === home)
    // One opened straight away, without coming from all workspaces
    property bool direct: false
    function start(): void {
        spaces = all;
        const here = spaces.find(w => w.active);
        direct = Ui.page === "windows" && here !== undefined && here.toplevels.values.length > 0;
        inside = "";
        shownInside = "";
        typed = "";
        shownTyped = "";
        at = Math.max(0, spaces.findIndex(w => w.active));
        if (direct) { inside = here.name; at = Math.max(0, windows.findIndex(w => w.activated)); }
        home = here?.name ?? "";
        got = {};
        last = null;
        ready = part > 0 || !here?.toplevels.values.length;
        patience.restart();
        alive = true;
        keys.forceActiveFocus();
    }
    Connections {
        target: Ui
        function onPageChanged(): void {
            if (!root.on || !root.alive) return;
            const here = root.spaces.find(w => w.active);
            root.direct = false;
            root.inside = Ui.page === "windows" && here?.toplevels.values.length ? here.name : "";
        }
    }
    // The pointer chooses when it moves, and not when things move under it.
    property var last: null
    function steer(to: point, index: int): void { const moved = last !== null && (last.x !== to.x || last.y !== to.y); last = to; if (moved && part > 0.98 && !Ui.pulling) at = index; }
    function up(): void { if (typed) typed = ""; else if (direct || !inside) Ui.close(); else inside = ""; }
    property string shownInside: ""        // keeps the last one while it fades
    property string shownTyped: ""
    onTypedChanged: { if (typed) { shownTyped = typed; at = 0; } else if (inside) shownTyped = ""; else at = Math.max(0, spaces.findIndex(w => w.active)); }
    onInsideChanged: { if (inside) shownTyped = ""; if (inside) { shownInside = inside; at = 0; } else at = Math.max(0, spaces.findIndex(w => w.name === shownInside)); }

    function dispatch(what: string): void { Quickshell.execDetached(["hyprctl", "dispatch", what]); }
    function address(window: var): string { return "address:0x" + window.address.replace(/^0x/, ""); }
    // This window holds the keyboard. When it lets go, Hyprland returns to the window from before, and to its workspace.
    // So the way to the chosen one starts a moment later.
    property var way: null
    Timer { id: free; interval: 50; onTriggered: { root.way?.(); root.way = null; } }
    function leave(to: var): void { way = to; Ui.close(); free.restart(); }
    // Hyprland changes the workspace at once behind this, because the way there is what you see here.
    function hop(to: string): void { Tasks.lua(`require("still").hop(${to})`); }
    function goTo(window: var): void { leave(window.workspace?.name === "special:minimized" ? () => Tasks.back(window) : () => hop(`hl.dsp.focus({ window = "${address(window)}" })`)); }
    function goIn(name: string): void { home = name; leave(() => hop(`hl.dsp.focus({ workspace = ${Compositor.q(name)} })`)); }

    Item {
        anchors.fill: parent
        // It looks like what is behind it at first, so it can be there almost at once.
        opacity: Math.min(1, root.part * (root.homeAt >= 0 || root.deep ? 7 : 1))
        // As one picture, or the wallpaper would show through the windows
        layer.enabled: opacity > 0 && opacity < 1
        Image { anchors.fill: parent; source: root.alive && Paper.now ? "file://" + Paper.now : ""; sourceSize: Qt.size(root.width, root.height); fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.86 * Math.min(1, root.part) }
        MouseArea { anchors.fill: parent; onClicked: root.up(); onWheel: wheel => { if (wheel.angleDelta.y > 0 && root.deep) root.up(); } }

        Item {
            id: keys
            focus: true
            Keys.onPressed: event => {
                const count = root.deep ? root.windows.length : root.spaces.length + 1, across = root.deep ? spread.across : level.across;
                const step = ({ [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -across, [Qt.Key_Down]: across })[event.key];
                if (step !== undefined) root.at = Math.max(0, Math.min(count - 1, root.at + step));
                else if (event.key === Qt.Key_Tab && count) root.at = (root.at + 1) % count;
                else if (event.key === Qt.Key_Escape) root.up();
                else if (event.key === Qt.Key_Backspace && root.typed) root.typed = event.modifiers & Qt.ControlModifier ? "" : root.typed.slice(0, -1);
                else if (event.key === Qt.Key_Backspace && root.inside) root.up();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (root.deep) { if (root.windows[root.at]) root.goTo(root.windows[root.at]); }
                    else if (root.spaces[root.at]?.toplevels.values.length) root.inside = root.spaces[root.at].name;
                    else if (root.spaces[root.at]) root.goIn(root.spaces[root.at].name);
                    else if (root.at === root.spaces.length) root.goIn(root.fresh);
                } else if (!root.typed && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) root.goIn(event.text);
                else if (event.text && event.text >= " " && event.text !== "\x7f" && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && (root.typed || event.text.trim())) root.typed += event.text;
                else return;
                event.accepted = true;
            }
        }

        // ---- every workspace

        Grid {
            id: level
            readonly property int across: Math.ceil(Math.sqrt(root.spaces.length))
            readonly property int down: Math.max(1, Math.ceil(root.spaces.length / Math.max(1, across)))
            readonly property real wide: Math.min((root.width - 160 - (across - 1) * spacing) / Math.max(1, across), (root.height - 210 - (down - 1) * spacing) / down * root.width / root.height)
            readonly property real shrink: wide / root.width
            // Which one a dragged window is over
            property string over: ""
            property bool carrying: false
            anchors { centerIn: parent; verticalCenterOffset: -30 }
            columns: Math.max(1, across)
            spacing: 26
            enabled: !root.deep
            opacity: root.deep ? 0 : 1
            visible: opacity > 0
            scale: root.deep ? 1.25 : 1
            // Seen from close by, the workspace you come from fills the screen.
            transform: Scale {
                readonly property Item cell: cells.count && root.homeAt >= 0 ? cells.itemAt(root.homeAt) : null
                readonly property real most: cell ? root.width / level.wide : 1.06
                function still(middle: real, at: real, size: real): real { return cell ? (most * (at + size / 2) - middle) / (most - 1) : middle; }
                xScale: Math.pow(most, 1 - root.part)
                yScale: xScale
                origin.x: still(root.width / 2 - level.x, cell?.x ?? 0, cell?.width ?? 0)
                origin.y: still(root.height / 2 - level.y, cell?.y ?? 0, cell?.height ?? 0)
            }
            Fade on opacity { enabled: !root.direct; come: 200 }
            Glide on scale { enabled: !root.direct; time: 0.26 }

            Repeater {
                id: cells
                model: ScriptModel { values: root.spaces }

                Item {
                    id: cell
                    required property HyprlandWorkspace modelData
                    required property int index
                    readonly property bool chosen: root.at === index
                    width: level.wide
                    height: level.wide * root.height / root.width
                    z: held ? 1 : 0
                    property bool held: false
                    // How much it looks like a cell, and not like the workspace itself
                    readonly property real apart: index === root.homeAt ? Math.max(0, Math.min(1, root.part)) : 1

                    Rectangle {
                        anchors { fill: parent; margins: -4 }
                        radius: Theme.r(26)
                        color: "transparent"
                        opacity: Math.max(0, Math.min(1, root.part * 2 - 1))
                        border { width: 2; color: level.over === cell.modelData.name ? Theme.second : cell.chosen ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Theme.r(22) * cell.apart
                        color: Theme.card; border { width: Theme.hair * cell.apart; color: Theme.line }
                        Image { anchors.fill: parent; source: Paper.now ? "file://" + Paper.now : ""; sourceSize: Qt.size(960, 540); fillMode: Image.PreserveAspectCrop; opacity: 1 - 0.6 * cell.apart; asynchronous: true }
                    }
                    Dots { anchors.centerIn: parent; opacity: cell.apart; visible: !cell.modelData.toplevels.values.length; text: cell.modelData.name; pitch: 10; dot: 7; unlit: 0.12 }

                    HoverHandler { cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered) root.steer(point.scenePosition, cell.index) }
                    TapHandler { onTapped: cell.modelData.toplevels.values.length ? root.inside = cell.modelData.name : root.goIn(cell.modelData.name) }

                    Repeater {
                        model: cell.modelData.toplevels

                        Item {
                            id: win
                            required property HyprlandToplevel modelData
                            readonly property var info: modelData.lastIpcObject
                            readonly property real restX: ((info?.at?.[0] ?? 0) - root.screen.x) * level.shrink
                            readonly property real restY: ((info?.at?.[1] ?? 0) - root.screen.y) * level.shrink
                            visible: info?.at !== undefined
                            x: restX + (pull.active ? pull.activeTranslation.x : 0)
                            y: restY + (pull.active ? pull.activeTranslation.y : 0)
                            Glide on x { id: slideX; enabled: !pull.active && root.part > 0.98 }
                            Glide on y { id: slideY; enabled: !pull.active && root.part > 0.98 }
                            width: Math.max(12, (info?.size?.[0] ?? 0) * level.shrink)
                            height: Math.max(12, (info?.size?.[1] ?? 0) * level.shrink)
                            z: pull.active ? 10 : info?.floating ? 2 : 1
                            opacity: pull.active ? 0.85 : 1

                            Picture { anchors.fill: parent; window: win.modelData; corner: 10; bright: over.hovered; shade: cell.apart }
                            HoverHandler { id: over }
                            // Carry a window to another workspace.
                            DragHandler {
                                id: pull
                                target: null
                                property Toss toss: Toss {}
                                function aimed(x: real, y: real): string {
                                    const p = win.mapToItem(level, x, y), q = extra.mapFromItem(level, p.x, p.y);
                                    return extra.contains(q) ? root.fresh : level.childAt(p.x, p.y)?.modelData?.name ?? "";
                                }
                                property point grip
                                onActiveChanged: {
                                    cell.held = active;
                                    level.carrying = active;
                                    if (active) { toss.start(); return; }
                                    // Thrown, it lands on the workspace it was on its way to.
                                    toss.stop();
                                    if (Math.hypot(toss.x, toss.y) > 500) level.over = aimed(grip.x + toss.reach(toss.x), grip.y + toss.reach(toss.y)) || level.over;
                                    slideX.push = toss.x;
                                    slideY.push = toss.y;
                                    if (level.over && level.over !== cell.modelData.name) {
                                        root.dispatch(`hl.dsp.window.move({ workspace = ${Compositor.q(level.over)}, follow = false, window = "${root.address(win.modelData)}" })`);
                                        again.restart();
                                    }
                                    level.over = "";
                                }
                                onCentroidChanged: {
                                    if (!active) return;
                                    grip = centroid.position;
                                    toss.at(centroid.scenePosition.x, centroid.scenePosition.y);
                                    level.over = aimed(grip.x, grip.y);
                                }
                            }
                        }
                    }
                    Rectangle {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 12 }
                        visible: cell.modelData.toplevels.values.length > 0
                        opacity: cell.apart
                        width: number.width + 22
                        height: 34
                        radius: Theme.r(17)
                        color: cell.modelData.focused ? Theme.ink : Theme.ground
                        z: 20
                        Dots { id: number; anchors.centerIn: parent; text: cell.modelData.name; pitch: 3; dot: 2; unlit: 0; color: cell.modelData.focused ? Theme.ground : Theme.ink }
                    }
                }
            }
        }
        // One more: a click goes there, and a window can be dropped on it.
        Rectangle {
            id: extra
            readonly property bool lit: level.over === root.fresh
            readonly property bool chosen: root.at === root.spaces.length
            anchors { horizontalCenter: parent.horizontalCenter; top: level.bottom; topMargin: 26 }
            width: level.carrying ? Math.min(level.width, 640) : 150
            height: 52
            radius: Theme.r(26)
            opacity: level.opacity * Math.max(0, Math.min(1, root.part * 2 - 1))
            visible: opacity > 0
            enabled: level.enabled
            color: lit ? Theme.second : Theme.card
            border { width: 2; color: chosen && !lit ? Theme.ink : "transparent" }
            Glide on width { time: 0.26 }
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Icon { anchors.centerIn: parent; path: Icons.plus; size: 24; color: extra.lit ? Theme.ground : extra.chosen ? Theme.ink : Theme.soft }
            HoverHandler { cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered) root.steer(point.scenePosition, root.spaces.length) }
            TapHandler { onTapped: root.goIn(root.fresh) }
        }
        // Once at once, and once when Hyprland has finished moving things.
        Timer { id: again; property int left: 0; interval: 160; repeat: true; onRunningChanged: if (running) left = 3; onTriggered: { Hyprland.refreshToplevels(); if (!--left) stop(); } }

        // ---- the windows of one workspace

        Item {
            id: spread
            readonly property var windows: root.shownTyped ? root.found : root.ordered(root.spaces.find(w => w.name === root.shownInside))
            readonly property int across: Math.max(1, Math.ceil(Math.sqrt(windows.length)))
            readonly property int down: Math.max(1, Math.ceil(windows.length / across))
            anchors { fill: parent; margins: 80; topMargin: 110; bottomMargin: 90 }
            enabled: root.deep
            opacity: root.deep ? 1 : 0
            visible: opacity > 0
            scale: root.deep ? 1 : 0.86
            Fade on opacity { enabled: !root.direct; come: 200 }
            Glide on scale { enabled: !root.direct; time: 0.26 }
            // From 0, where the windows are on the workspace, to 1, spread out
            readonly property real part: root.shownTyped ? 1 : root.part

            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 26 }
                spacing: 14
                opacity: Math.min(1, spread.part)
                Dots { visible: !root.shownTyped; anchors.verticalCenter: parent.verticalCenter; text: root.shownInside; pitch: 5; dot: 4; unlit: 0 }
                Icon { visible: root.shownTyped !== ""; anchors.verticalCenter: parent.verticalCenter; path: Icons.search; size: 20 }
                Label { visible: root.shownTyped !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.shownTyped; size: 22; strong: true }
                Label { anchors.verticalCenter: parent.verticalCenter; text: !spread.windows.length ? "No results" : spread.windows.length + (spread.windows.length === 1 ? " window" : " windows"); size: 15; color: Theme.soft }
            }

            Repeater {
                model: ScriptModel { values: spread.windows }

                Item {
                    id: slot
                    required property HyprlandToplevel modelData
                    required property int index
                    readonly property var size: modelData.lastIpcObject?.size ?? [16, 9]
                    readonly property int line: Math.floor(index / spread.across)
                    readonly property int inLine: line === spread.down - 1 ? spread.windows.length - line * spread.across : spread.across
                    readonly property real roomX: spread.width / spread.across - 36
                    readonly property real roomY: spread.height / spread.down - 66
                    readonly property real k: Math.min(roomX / size[0], roomY / size[1], 1)
                    readonly property bool chosen: root.at === index
                    readonly property var rest: modelData.lastIpcObject?.at ?? [0, 0]
                    function between(from: real, to: real): real { return from + (to - from) * spread.part; }
                    width: between(size[0], size[0] * k)
                    height: between(size[1], size[1] * k)
                    x: between(rest[0] - root.screen.x - spread.x, (spread.width - inLine * (roomX + 36)) / 2 + (index % spread.across + 0.5) * (roomX + 36) - size[0] * k / 2)
                    y: between(rest[1] - root.screen.y - spread.y, (line + 0.5) * spread.height / spread.down - size[1] * k / 2 - 12)
                    z: spread.part < 1 && chosen ? 1 : 0
                    Glide on x { enabled: spread.part === 1; time: 0.26 }
                    Glide on y { enabled: spread.part === 1; time: 0.26 }

                    Rectangle { anchors { fill: parent; margins: -4 } radius: Theme.r(18); color: "transparent"; border { width: 2; color: slot.chosen ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } } }
                    Picture { anchors.fill: parent; window: slot.modelData; corner: 14; live: true; bright: true }

                    Row {
                        anchors { top: parent.bottom; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                        spacing: 9
                        opacity: Math.min(1, spread.part)
                        IconImage { implicitSize: 22; source: Apps.icon(slot.modelData.lastIpcObject?.class ?? "") }
                        Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, slot.roomX - 40); text: slot.modelData.title; size: 13; color: slot.chosen ? Theme.ink : Theme.soft }
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered) root.steer(point.scenePosition, slot.index) }
                    TapHandler { onTapped: root.goTo(slot.modelData) }
                    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: slot.modelData.wayland?.close() }

                    Rectangle {
                        anchors { right: parent.right; top: parent.top; margins: -10 }
                        width: 32
                        height: 32
                        radius: 16
                        color: cross.hovered ? Theme.alert : Theme.raised
                        opacity: hover.hovered ? 1 : 0
                        visible: opacity > 0
                        Fade on opacity {}
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Icon { anchors.centerIn: parent; path: Icons.close; size: 14 }
                        HoverHandler { id: cross; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: slot.modelData.wayland?.close() }
                    }
                }
            }
        }
    }

    // A window as it looks right now, and its icon until there is a picture.
    component Picture: ClippingRectangle {
        id: shot
        property HyprlandToplevel window
        property real corner: 10
        property bool live: false
        property bool bright: false
        property real shade: 1
        radius: corner
        color: Theme.raised
        ScreencopyView { id: view; anchors.fill: parent; captureSource: root.alive && (shot.live || !root.direct) ? shot.window?.wayland ?? null : null; live: shot.live; paintCursor: false; onHasContentChanged: if (hasContent) root.arrived(shot.window, shot.live) }
        IconImage { anchors.centerIn: parent; visible: !view.hasContent; implicitSize: Math.min(48, parent.height * 0.5); source: Apps.icon(shot.window?.lastIpcObject?.class ?? "") }
        Item { anchors.fill: parent; opacity: shot.shade; Rectangle { anchors.fill: parent; color: "black"; opacity: shot.bright ? 0 : 0.18; Fade on opacity {} } }
    }
}
