pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// Three notches along the top, in one see-through window. It always has the size of the screen: when a window
// changes its size, Hyprland shows its last picture squeezed into the new one for a moment. The mask lets the pointer
// through everywhere else, until something is open: then a click beside it closes it. The room they need is kept
// free by Reserve.qml.
PanelWindow {
    id: root
    readonly property string monitor: screen.name
    readonly property string open: Ui.screen === monitor ? Ui.open : ""
    readonly property var toast: Ui.screen === monitor ? Ui.toast : null

    anchors { top: true; left: true; right: true }
    implicitHeight: screen.height
    exclusionMode: ExclusionMode.Ignore
    readonly property bool busy: !["", "overview", "leave", "launcher", "board", "arrange", "walls"].includes(open)
    color: "transparent"
    WlrLayershell.namespace: "notches"
    // A window in full screen is above this layer. While there is something to say, or a panel is open, this comes to the front,
    // with only that notch: the others wait outside, and it goes back once the last one is out as well.
    WlrLayershell.layer: front ? WlrLayer.Overlay : WlrLayer.Top
    readonly property bool covered: [...ToplevelManager.toplevels.values].some(t => t.fullscreen && t.activated && [...t.screens].some(s => s.name === monitor))
    readonly property bool calls: covered && (toast !== null || busy || Clocks.ringing.length > 0)
    property bool front: false
    property bool jumps: false
    onCallsChanged: if (calls && !front) { jumps = front = true; jumps = false; } else rest()
    onCoveredChanged: if (!covered) front = false
    function rest(): void { if (front && !calls && [left, middle, right].every(n => n.y <= -Theme.bar)) front = false; }
    // Hyprland takes the pointer away whenever this changes. So the keyboard is taken once the button that opened a panel is up
    // again, and kept until it closes: a slider could be clicked but not dragged when every press gave it back.
    property bool taken: false
    function take(): void { taken = busy && (taken || !Ui.down); }
    Connections { target: Ui; function onDownChanged(): void { root.take(); } }
    // The shelf stays the same all the time: files are dragged out of it, and any change ends that.
    WlrLayershell.keyboardFocus: open === "shelf" ? WlrKeyboardFocus.OnDemand : taken ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // The bar can hide, and the pointer at the top edge brings it out. A panel that opens by a key only brings its own
    // notch, and one that closes shrinks into the bar before that slides away. While a panel is open, the other notches
    // stay the way they were.
    readonly property bool hides: Hide.now(Hide.bar(screen), screen)
    property bool out: false
    readonly property bool tucked: open === "arrange" || front || hides && !out
    function rests(notch: Item): bool { return notch.height < Theme.bar + 2; }
    onBusyChanged: { take(); if (!busy) late.restart(); }
    onHidesChanged: out = hides && touch.hovered
    Item {
        width: parent.width
        height: Theme.bar + 6
        HoverHandler { id: touch; onHoveredChanged: if (!hovered) late.restart(); else if (!root.busy) root.out = true }
        Timer { id: late; interval: Prefs.now.barStay * 1000; onTriggered: if (!touch.hovered && !root.busy) root.out = false }
    }
    Item { id: strip; width: parent.width; height: 3 }

    // Files held over the notch in the middle open the shelf. Hyprland says at first that they are in the middle of the screen,
    // wherever they are, and Qt tells nothing more unless something there wants them. So all of this window does, and only
    // what moves over the notch counts.
    DropArea {
        anchors.fill: parent
        enabled: !Shelf.leaving
        keys: ["text/uri-list"]
        onPositionChanged: drag => {
            if (Ui.open === "shelf" || drag.y > middle.height || Math.abs(drag.x - middle.x - middle.width / 2) > middle.width / 2) return;
            Shelf.pulled = Shelf.coming = true;
            Ui.toggle("shelf", root.monitor);
        }
        onDropped: drop => drop.accepted = false
    }
    MouseArea { id: beside; anchors.fill: parent; enabled: root.busy; acceptedButtons: Qt.AllButtons; onPressed: Ui.close() }
    mask: Region {
        Region { item: root.busy && !Shelf.leaving ? beside : null }
        Region { item: root.hides ? strip : null }
        Region { item: left }
        Region { item: middle }
        Region { item: right }
    }
    Shortcut { sequence: "Escape"; enabled: root.busy; onActivated: Ui.page ? Ui.page = "" : Ui.close() }

    // What the icon under the pointer is
    Rectangle {
        id: tip
        readonly property var of: Ui.tip && !root.open && !Ui.down && Ui.tip.parent?.Window.window === Window.window ? Ui.tip : null
        property real center
        property string said
        function follow(): void { if (!of) return; said = of.text; center = of.parent.mapToItem(null, of.parent.width / 2, 0).x; }
        onOfChanged: follow()
        Connections { target: tip.of; function onTextChanged(): void { tip.follow(); } }
        x: Math.round(Math.max(8, Math.min(parent.width - width - 8, center - width / 2)))
        y: Theme.bar + 8
        width: Math.ceil(Math.min(spelled.implicitWidth, 420)) + 22
        height: 28
        radius: Theme.pic(10)
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        opacity: of ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}
        Glide on x { enabled: tip.opacity > 0.5 }
        Label { id: spelled; anchors.centerIn: parent; width: parent.width - 22; text: tip.said; size: 13; value: false }
    }

    // ---- left: workspaces

    Notch {
        id: left
        readonly property Item view: ({ window: windowMenu })[root.open]?.item ?? null
        readonly property bool big: root.open === "window"
        x: Theme.edge
        y: !big && root.rests(left) && (root.tucked || !Prefs.sides.left.length) ? -Theme.bar - 6 : 0
        Glide on y { enabled: !root.jumps; time: 0.26 }
        onYChanged: root.rest()
        bodyWidth: big ? (view?.width ?? 300) + Theme.pad * 2 : start.width + 14
        bodyHeight: big ? (view?.height ?? 200) + Theme.bar + Theme.pad : Theme.bar
        corner: big ? 28 : 16
        glass: big ? 1 : Prefs.now.barGlass

        Row { id: start; x: 5; height: Theme.bar; spacing: 3; BarSide { model: Prefs.sides.left; monitor: root.monitor } }
        View { id: windowMenu; from: Ui.spot.x - left.x - x; x: Theme.pad; y: Theme.bar; shown: root.open === "window"; sourceComponent: WindowMenu {} }
    }

    // ---- middle: the clock, and whatever is new

    Loader {
        anchors.fill: middle
        active: Glow.way !== "" && !root.open || (item?.visible ?? false)
        sourceComponent: Lights { way: root.open ? "" : Glow.way; value: Glow.value; corner: middle.cornerNow }
    }
    Notch {
        id: middle
        readonly property string now: ["hub", "clips", "symbols", "keys", "clockMenu", "shelf"].includes(root.open) ? root.open : Clocks.ringing.length ? "ring" : root.toast?.kind ?? "clock"
        readonly property Item view: ({ hub, clips, symbols, keys, clockMenu, shelf, level, words, gauge, track, ring, notification: notice })[now]?.item ?? null
        readonly property int around: ["hub", "keys", "clockMenu", "shelf"].includes(now) ? Theme.pad : 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: now === "clock" && root.rests(middle) && (root.tucked || !Prefs.sides.middle.length && !Record.on) ? -Theme.bar - 6 : 0
        Glide on y { enabled: !root.jumps; time: 0.26 }
        onYChanged: root.rest()
        bodyWidth: now === "clock" ? clock.width + 28 : (view?.width ?? 300) + around * 2
        bodyHeight: now === "clock" ? Theme.bar : (view?.height ?? Theme.bar) + around * 2
        glass: now === "clock" ? Prefs.now.barGlass : 1
        corner: now === "clock" ? 16 : now === "level" || now === "words" ? 20 : 28

        HoverHandler { onHoveredChanged: Ui.hold(hovered) }
        MouseArea { anchors.fill: parent; enabled: middle.now === "clock"; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onPressed: mouse => { if (mouse.button === Qt.RightButton) Ui.toggle("clockMenu", root.monitor); } onClicked: mouse => { if (mouse.button === Qt.LeftButton) Ui.toggle("hub", root.monitor); } }

        Row {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            height: Theme.bar
            spacing: 3
            opacity: middle.now === "clock" ? 1 : 0
            Fade on opacity { wait: 70; come: 140; go: 70 }
            // While a video is made there is a way to end it, whatever you put in the bar.
            BarPiece { kind: "record"; monitor: root.monitor; visible: Record.on && ![...Prefs.sides.left, ...Prefs.sides.middle, ...Prefs.sides.right].includes("record") }
            BarSide { model: Prefs.sides.middle; monitor: root.monitor; sits: middle.now === "clock" }
        }

        View { id: shelf; x: Theme.pad; y: Theme.pad; shown: middle.now === "shelf"; sourceComponent: ShelfPanel {} }
        View { id: hub; from: Ui.spot.x - middle.x - x; x: Theme.pad; y: Theme.pad; shown: middle.now === "hub"; sourceComponent: Hub {} }
        View {
            id: clockMenu
            from: Ui.spot.x - middle.x - x
            x: Theme.pad
            y: Theme.pad
            shown: middle.now === "clockMenu"
            sourceComponent: Menu {
                rows: [
                    { icon: Notifs.quiet ? Icons.bellOff : Icons.bell, text: "Do not disturb", on: Notifs.quiet, run: () => Notifs.hush(!Notifs.quiet, 0) },
                    Notifs.list.length > 0 && { icon: Icons.close, text: "Clear notifications", run: () => Notifs.clear() },
                    "line",
                    { icon: Icons.clip, text: "Clipboard", key: "Super V", run: () => Qt.callLater(Ui.toggle, "clips", root.monitor) },
                    { icon: Icons.free, text: "Floating workspace", key: "Super T", run: () => Quickshell.execDetached(["hyprctl", "eval", 'require("free")()']) },
                    { icon: Icons.up, text: "Auto-hide", key: "Super Shift B", on: Hide.on, run: () => Hide.flip() },
                    { icon: Icons.cog, text: "Settings", key: "Super I", run: () => Prefs.shown = true },
                    { icon: Icons.list, text: "Keyboard shortcuts", key: "Super /", run: () => Qt.callLater(Ui.toggle, "keys", root.monitor) },
                    { icon: Icons.again, text: "Restart shell", run: () => Quickshell.execDetached(["systemctl", "--user", "restart", "quickshell"]) }
                ]
            }
        }
        View { id: keys; x: Theme.pad; y: Theme.pad; shown: middle.now === "keys"; sourceComponent: Shortcuts {} }
        View { id: clips; shown: middle.now === "clips"; sourceComponent: ClipList { onClosed: Ui.close() } }
        View { id: symbols; shown: middle.now === "symbols"; sourceComponent: Symbols { onClosed: Ui.close() } }
        View {
            id: level
            shown: middle.now === "level"
            sourceComponent: Item {
                width: 300
                height: 52
                Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; path: Ui.level?.icon ?? Icons.sound; color: Ui.level?.dim ? Theme.soft : Theme.accent }
                DotBar {
                    x: 48
                    anchors.verticalCenter: parent.verticalCenter
                    columns: 24
                    rows: 2
                    value: (Ui.level?.value ?? 0) / (Ui.level?.most ?? 1)
                    color: Ui.level?.dim ? Theme.soft : Theme.ink
                    last: Ui.level?.dim ? Theme.soft : Theme.second
                }
                Dots { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: Math.round((Ui.level?.value ?? 0) * 100); pitch: 3; dot: 2; unlit: 0 }
            }
        }
        View {
            id: words
            shown: middle.now === "words"
            sourceComponent: Row {
                height: 48
                spacing: 12
                leftPadding: 20
                rightPadding: Ui.words?.choice ? 9 : 22
                Icon { visible: !swatch.visible; anchors.verticalCenter: parent.verticalCenter; path: Ui.words?.icon ?? ""; color: Ui.words?.alert ? Theme.alert : Theme.accent }
                // A color that was picked
                Rectangle { id: swatch; visible: !!Ui.words?.tone; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: Ui.words?.tone ?? "transparent"; border { width: 1; color: Theme.soft } }
                Label { height: 48; verticalAlignment: Text.AlignVCenter; text: Ui.words?.text ?? ""; strong: true }
                Pick { visible: !!Ui.words?.choice; anchors.verticalCenter: parent.verticalCenter; text: Ui.words?.choice ?? ""; main: true; onTapped: { const run = Ui.words.run; Ui.toast = null; run(); } }
            }
        }
        View {
            id: gauge
            shown: middle.now === "gauge"
            sourceComponent: Item {
                readonly property var it: Ui.gauge
                width: 372
                height: 76
                Icon { x: 22; y: 17; path: parent.it?.icon ?? ""; size: 20; color: parent.it?.alert ? Theme.alert : Theme.ink }
                Label { x: 54; y: 15; text: parent.it?.text ?? ""; strong: true }
                DotBar { x: 54; y: 46; columns: parent.it?.choice ? 24 : 42; pitch: 7; dot: 5; value: parent.it?.value ?? 0; color: parent.it?.alert ? Theme.alert : Theme.ink; last: Theme.second }
                Pick { visible: !!parent.it?.choice; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: parent.it?.choice ?? ""; main: true; onTapped: { const run = parent.it.run; Ui.toast = null; run(); } }
            }
        }
        View { id: ring; shown: middle.now === "ring"; sourceComponent: Ring {} }
        View { id: track; shown: middle.now === "track"; sourceComponent: Player { width: Theme.panel; height: implicitHeight } }
        View {
            id: notice
            shown: middle.now === "notification"
            sourceComponent: Notice { width: Theme.panel + 20; height: implicitHeight; it: Ui.notice?.it ?? null; onDone: Ui.toast = null }
        }
    }

    // ---- right: status

    Notch {
        id: right
        readonly property bool big: ["control", "statusMenu", "tray"].includes(root.open)
        readonly property Item view: ({ control, statusMenu, tray: trayMenu })[root.open]?.item ?? null
        anchors { right: parent.right; rightMargin: Theme.edge }
        y: !big && root.rests(right) && (root.tucked || !Prefs.sides.right.length) ? -Theme.bar - 6 : 0
        Glide on y { enabled: !root.jumps; time: 0.26 }
        onYChanged: root.rest()
        bodyWidth: big ? Math.max(view?.width ?? 0, 272) + Theme.pad * 2 : status.width + 20
        bodyHeight: big ? (view?.implicitHeight ?? 200) + Theme.bar + Theme.pad : Theme.bar
        corner: big ? 28 : 16
        glass: big ? 1 : Prefs.now.barGlass

        MouseArea {
            width: parent.width
            height: Theme.bar
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: mouse => { if (mouse.button === Qt.RightButton) Ui.toggle("statusMenu", root.monitor); }
            onClicked: mouse => { if (mouse.button === Qt.LeftButton) Ui.toggle("control", root.monitor); }
            onWheel: wheel => Audio.step(Math.sign(wheel.angleDelta.y))
        }
        Row {
            id: status
            anchors { right: parent.right; rightMargin: 14 }
            height: Theme.bar
            spacing: 3
            // Always there while something uses the camera and the like, whatever you put in the bar
            BarPiece { kind: "privacy"; monitor: root.monitor; visible: (item?.wanted ?? false) && ![...Prefs.sides.left, ...Prefs.sides.middle, ...Prefs.sides.right].includes("privacy") }
            BarSide { model: Prefs.sides.right; monitor: root.monitor }
        }
        View { id: control; from: Ui.spot.x - right.x - x; x: Theme.pad; y: Theme.bar; shown: root.open === "control"; sourceComponent: Control {} }
        View { id: trayMenu; from: Ui.spot.x - right.x - x; x: Theme.pad; y: Theme.bar; shown: root.open === "tray"; sourceComponent: TrayMenu {} }
        View {
            id: statusMenu
            from: Ui.spot.x - right.x - x
            x: Theme.pad
            y: Theme.bar
            shown: root.open === "statusMenu"
            function page(name: string): void { Ui.tab = 0; Ui.visit(name, root.monitor); }
            sourceComponent: Menu {
                rows: [
                    { icon: Icons.wifi, text: "Network", run: () => Qt.callLater(statusMenu.page, "network") },
                    { icon: Icons.shield, text: Net.vpnOn ? "Disconnect VPN" : "Connect VPN", on: Net.vpnOn, run: () => Net.toggleVpn() },
                    { icon: Icons.bluetooth, text: "Bluetooth", run: () => Qt.callLater(statusMenu.page, "bluetooth") },
                    { icon: Icons.sun, text: "Brightness", run: () => Qt.callLater(statusMenu.page, "bright") },
                    { icon: Icons.bolt, text: "Battery", run: () => Qt.callLater(statusMenu.page, "battery") },
                    "line",
                    { icon: Audio.muted ? Icons.muted : Icons.sound, text: "Mute sound", on: Audio.muted, run: () => Audio.sink.muted = !Audio.sink.muted },
                    { icon: Audio.micMuted ? Icons.micOff : Icons.mic, text: "Mute microphone", on: Audio.micMuted, run: () => Audio.source.muted = !Audio.source.muted }
                ]
            }
        }
    }
    PressWatch {}
}
