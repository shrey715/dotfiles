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
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "overview" && Ui.screen === monitor
    property bool alive: false             // while it can be seen
    property string inside: ""             // the workspace whose windows are spread out
    property int at: 0                     // chosen with the keys

    readonly property var live: Hyprland.workspaces.values.filter(w => !w.name.startsWith("special") && w.monitor?.name === monitor)
    // While this is open every workspace stays where it is: Hyprland drops one whose last window left, and all after it would
    // slide away under the pointer. New ones go to the end.
    property var places: []
    onLiveChanged: if (alive && live.some(w => !places.includes(w.name))) places = [...places, ...live.map(w => w.name).filter(n => !places.includes(n))]
    readonly property var spaces: alive ? places.map(name => live.find(w => w.name === name) ?? { name, gone: true, active: false, focused: false, toplevels: { values: [] } }) : live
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
    readonly property string fresh: { const all = [...Hyprland.workspaces.values.map(w => w.id), ...places.map(Number)]; let n = 1; while (all.includes(n)) n++; return String(n); }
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

    onOnChanged: {
        if (!on) { if (direct) fly.go(0); return; }
        Hyprland.refreshToplevels();
        // Ui.page is only known after this, when Ui.survey opened it.
        Qt.callLater(start);
    }
    // One opened straight away, without coming from all workspaces
    property bool direct: false
    function start(): void {
        if (!on) return;
        if (!alive) places = live.map(w => w.name);
        const here = live.find(w => w.active);
        direct = Ui.page === "windows" && here !== undefined && here.toplevels.values.length > 0;
        inside = "";
        shownInside = "";
        typed = "";
        shownTyped = "";
        at = Math.max(0, spaces.findIndex(w => w.active));
        if (direct) { inside = here.name; at = Math.max(0, windows.findIndex(w => w.activated)); }
        fly.stop();
        spread.part = direct ? 0 : 1;
        alive = true;
        if (direct) fly.go(1);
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
    function up(): void { if (typed) typed = ""; else if (direct || !inside) Ui.close(); else inside = ""; }
    property string shownInside: ""        // keeps the last one while it fades
    property string shownTyped: ""
    onTypedChanged: { if (typed) { shownTyped = typed; at = 0; spread.part = 1; } else if (inside) shownTyped = ""; else at = Math.max(0, spaces.findIndex(w => w.active)); }
    onInsideChanged: { if (inside) shownTyped = ""; if (inside) { shownInside = inside; at = 0; } else at = Math.max(0, spaces.findIndex(w => w.name === shownInside)); }

    function dispatch(what: string): void { Quickshell.execDetached(["hyprctl", "dispatch", what]); }
    function address(window: var): string { return "address:0x" + window.address.replace(/^0x/, ""); }
    // This window holds the keyboard. When it lets go, Hyprland returns to the window from before, and to its workspace.
    // So the way to the chosen one starts a moment later.
    property var way: null
    Timer { id: free; interval: 50; onTriggered: { root.way?.(); root.way = null; } }
    function leave(to: var): void { way = to; Ui.close(); free.restart(); }
    function goTo(window: var): void { leave(window.workspace?.name === "special:minimized" ? () => Tasks.back(window) : () => dispatch(`hl.dsp.focus({ window = "${address(window)}" })`)); }
    function goIn(name: string): void { leave(() => dispatch(`hl.dsp.focus({ workspace = ${Compositor.q(name)} })`)); }

    Item {
        id: all
        anchors.fill: parent
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.t(220); easing.type: Easing.InOutQuad; onRunningChanged: if (!running && !root.on) root.alive = false } }

        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.86 }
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
            scale: root.deep ? 1.25 : root.on ? 1 : 1.06
            Behavior on opacity { enabled: !root.direct; NumberAnimation { duration: Theme.t(220); easing.type: Easing.InOutQuad } }
            Behavior on scale { enabled: !root.direct; NumberAnimation { duration: Theme.t(340); easing.type: Easing.OutCubic } }

            Repeater {
                id: cells
                model: root.spaces

                Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool chosen: root.at === index
                    width: level.wide
                    height: level.wide * root.height / root.width
                    z: held ? 1 : 0
                    property bool held: false

                    Rectangle {
                        anchors { fill: parent; margins: -4 }
                        radius: Theme.r(26)
                        color: "transparent"
                        border { width: 2; color: level.over === cell.modelData.name ? Theme.second : cell.chosen || hover.hovered ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Theme.r(22)
                        color: Theme.card; border { width: Theme.hair; color: Theme.line }
                        Image { anchors.fill: parent; source: Paper.now ? "file://" + Paper.now : ""; sourceSize: Qt.size(960, 540); fillMode: Image.PreserveAspectCrop; opacity: 0.4; asynchronous: true }
                    }
                    Dots { anchors.centerIn: parent; visible: !cell.modelData.toplevels.values.length; text: cell.modelData.name; pitch: 10; dot: 7; unlit: 0.12 }

                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) root.at = cell.index }
                    TapHandler { onTapped: cell.modelData.toplevels.values.length ? root.inside = cell.modelData.name : root.goIn(cell.modelData.name) }

                    Repeater {
                        model: cell.modelData.gone ? 0 : cell.modelData.toplevels

                        Item {
                            id: win
                            required property HyprlandToplevel modelData
                            readonly property var info: modelData.lastIpcObject
                            readonly property real restX: ((info?.at?.[0] ?? 0) - root.screen.x) * level.shrink
                            readonly property real restY: ((info?.at?.[1] ?? 0) - root.screen.y) * level.shrink
                            visible: info?.at !== undefined
                            x: restX + (pull.active ? pull.activeTranslation.x : 0)
                            y: restY + (pull.active ? pull.activeTranslation.y : 0)
                            Behavior on x { enabled: !pull.active; NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutCubic } }
                            Behavior on y { enabled: !pull.active; NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutCubic } }
                            width: Math.max(12, (info?.size?.[0] ?? 0) * level.shrink)
                            height: Math.max(12, (info?.size?.[1] ?? 0) * level.shrink)
                            z: pull.active ? 10 : info?.floating ? 2 : 1
                            opacity: pull.active ? 0.85 : 1

                            Picture { anchors.fill: parent; window: win.modelData; corner: 10; bright: over.hovered }
                            HoverHandler { id: over }
                            // Carry a window to another workspace.
                            DragHandler {
                                id: pull
                                target: null
                                onActiveChanged: {
                                    cell.held = active;
                                    level.carrying = active;
                                    if (active) return;
                                    if (level.over && level.over !== cell.modelData.name) {
                                        root.dispatch(`hl.dsp.window.move({ workspace = ${Compositor.q(level.over)}, follow = false, window = "${root.address(win.modelData)}" })`);
                                        again.restart();
                                    }
                                    level.over = "";
                                }
                                onCentroidChanged: {
                                    if (!active) return;
                                    const p = win.mapToItem(level, centroid.position.x, centroid.position.y);
                                    const q = extra.mapFromItem(level, p.x, p.y);
                                    level.over = extra.contains(q) ? root.fresh : level.childAt(p.x, p.y)?.modelData?.name ?? "";
                                }
                            }
                        }
                    }
                    Rectangle {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 12 }
                        visible: cell.modelData.toplevels.values.length > 0
                        width: number.width + 22
                        height: 34
                        radius: Theme.knob(34)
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
            opacity: level.opacity
            visible: opacity > 0
            enabled: level.enabled
            color: lit ? Theme.second : Theme.card
            border { width: 2; color: chosen && !lit ? Theme.ink : "transparent" }
            Behavior on width { NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Icon { anchors.centerIn: parent; path: Icons.plus; size: 24; color: extra.lit ? Theme.ground : extra.chosen ? Theme.ink : Theme.soft }
            HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) root.at = root.spaces.length }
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
            Behavior on opacity { enabled: !root.direct; NumberAnimation { duration: Theme.t(220); easing.type: Easing.InOutQuad } }
            Behavior on scale { enabled: !root.direct; NumberAnimation { duration: Theme.t(340); easing.type: Easing.OutCubic } }
            // From 0, where the windows are on the workspace, to 1, spread out
            property real part: 1
            NumberAnimation { id: fly; target: spread; property: "part"; duration: Theme.t(300); easing.type: Easing.OutCubic; function go(to: real): void { stop(); from = spread.part; fly.to = to; start(); } }

            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 26 }
                spacing: 14
                opacity: spread.part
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
                    Behavior on x { enabled: spread.part === 1; NumberAnimation { duration: Theme.t(280); easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: spread.part === 1; NumberAnimation { duration: Theme.t(280); easing.type: Easing.OutCubic } }

                    Rectangle { anchors { fill: parent; margins: -4 } radius: Theme.r(18); color: "transparent"; border { width: 2; color: slot.chosen ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } } }
                    Picture { anchors.fill: parent; window: slot.modelData; corner: 14; live: true; bright: true }

                    Row {
                        anchors { top: parent.bottom; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                        spacing: 9
                        opacity: spread.part
                        IconImage { implicitSize: 22; source: Apps.icon(slot.modelData.lastIpcObject?.class ?? "") }
                        Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, slot.roomX - 40); text: slot.modelData.title; size: 13; color: slot.chosen ? Theme.ink : Theme.soft }
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) root.at = slot.index }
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
                        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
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
        radius: corner
        color: Theme.raised
        ScreencopyView { id: view; anchors.fill: parent; captureSource: root.alive ? shot.window?.wayland ?? null : null; live: shot.live; paintCursor: false }
        IconImage { anchors.centerIn: parent; visible: !view.hasContent; implicitSize: Math.min(48, parent.height * 0.5); source: Apps.icon(shot.window?.lastIpcObject?.class ?? "") }
        Rectangle { anchors.fill: parent; color: "black"; opacity: shot.bright ? 0 : 0.18; Behavior on opacity { NumberAnimation { duration: Theme.fast } } }
    }
}
