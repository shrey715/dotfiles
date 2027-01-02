pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// Wallpapers and presets, side by side. The chosen one is wide, the others are slices. Left, Right or the wheel go along,
// Up, Down or Tab change between the two, and Enter or a click takes it. Your own pictures can be added, and Delete puts one
// into the trash. A preset you changed can be saved, as itself (Ctrl + S) or as a new one, renamed (F2) and deleted.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "walls" && Ui.screen === monitor
    property bool alive: true
    signal gone()
    onAliveChanged: if (!alive) gone()
    property bool ready: false        // so that it fades in
    Component.onCompleted: { Walls.refresh(); home(); ready = true; keys.forceActiveFocus(); }
    property int tab: Ui.shelf
    Component.onDestruction: Ui.shelf = 0
    property int at: 0
    property string naming: ""        // new or rename, while a name is typed
    onAtChanged: naming = ""
    readonly property var walls: Walls.files
    // `id` differs between the two tabs, or a preset would take over the card of its wallpaper, which has no tile on it.
    readonly property var list: tab ? Flavors.list.map(p => { const look = Flavors.look(p); return { id: "preset " + p.name, name: p.name, file: Flavors.picture(look), look: Flavors.full(look.values), preset: p }; })
        : walls.map(f => ({ id: f, name: f.split("/").pop().replace(/\.\w+$/, "").replace(/[-_]+/g, " "), file: f, look: null, preset: null }))
    readonly property var chosen: list[at] ?? null
    readonly property bool inUse: chosen?.preset ? chosen.name === Flavors.active : false

    // To the one that is there now
    function home(): void { at = Math.max(0, tab ? Flavors.list.findIndex(p => p.name === Flavors.active) : walls.indexOf(Paper.now)); }
    onTabChanged: if (ready) { naming = ""; home(); }
    property bool moved: false        // until then it also follows the list, which takes a moment to be read
    onWallsChanged: if (ready && !tab && !moved) home()
    onListChanged: if (ready && at >= list.length) at = Math.max(0, list.length - 1)
    function step(by: int): void {
        moved = true;
        const to = Math.max(0, Math.min(list.length - 1, at + by));
        if (to === at && by) strip.nudge(by); else at = to;
    }
    function go(name: string): void { at = Math.max(0, list.findIndex(l => l.name === name)); }
    function take(): void {
        if (!chosen) return;
        const it = chosen;
        Ui.close();
        if (it.preset) { if (!inUse) Flavors.use(it.preset); } else if (it.file !== Paper.now) Paper.hang(it.file, false);
    }
    // The window to choose files would be behind this one.
    function add(): void { Ui.close(); Walls.add(f => { Ui.toggle("walls", root.monitor); if (f) fresh = f; }); }
    property string fresh: ""
    Connections { target: Walls; function onFilesChanged(): void { if (root.fresh && root.walls.includes(root.fresh)) { root.at = root.walls.indexOf(root.fresh); root.fresh = ""; } } }
    function drop(): void {
        if (!chosen || list.length < 2) return;
        if (chosen.preset) Flavors.drop(chosen.preset); else Walls.drop(chosen.file);
    }
    function name(what: string): void { naming = what; field.text = what === "rename" ? chosen.name : ""; field.forceActiveFocus(); field.selectAll(); }
    function named(text: string): void {
        if (text.trim()) go(naming === "rename" ? Flavors.rename(chosen.preset, text) : Flavors.saveAs(text));
        naming = "";
        keys.forceActiveFocus();
    }

    visible: alive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "walls"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Item {
        anchors.fill: parent
        opacity: root.on && root.ready ? 1 : 0
        Fade on opacity { come: Ui.keyed ? 80 : 170; go: 120 }
        onOpacityChanged: if (!root.on && !opacity) root.alive = false
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.72 }
        MouseArea { anchors.fill: parent; onClicked: Ui.close(); property real run: 0; onWheel: wheel => { run += wheel.angleDelta.y || -wheel.angleDelta.x; if (Math.abs(run) >= 60) { root.step(run > 0 ? -1 : 1); run = 0; } } }
        Item {
            id: keys
            focus: true
            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                if (event.key === Qt.Key_Left) root.step(-1);
                else if (event.key === Qt.Key_Right) root.step(1);
                else if ([Qt.Key_Up, Qt.Key_Down, Qt.Key_Tab, Qt.Key_Backtab].includes(event.key)) root.tab = 1 - root.tab;
                else if (ctrl && event.key === Qt.Key_S) { if (root.inUse && Flavors.edited) Flavors.save(); }
                else if (ctrl && event.key === Qt.Key_N) { if (root.tab) root.name("new"); }
                else if (ctrl && event.key === Qt.Key_Z) Undo.take();
                else if (event.key === Qt.Key_F2) { if (root.tab) root.name("rename"); }
                else if (event.key === Qt.Key_Home) root.at = 0;
                else if (event.key === Qt.Key_End) root.at = root.list.length - 1;
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.take();
                else if (event.key === Qt.Key_Delete) root.drop();
                else if (event.key === Qt.Key_Escape) Ui.close();
                else if (event.text && event.text > " ") { const n = root.list.length, i = [...Array(n).keys()].map(k => (root.at + 1 + k) % n).find(k => root.list[k].name.toLowerCase().startsWith(event.text.toLowerCase())); if (i !== undefined) root.at = i; }
                else return;
                event.accepted = true;
            }
        }

        Tabs { anchors { horizontalCenter: parent.horizontalCenter; bottom: strip.top; bottomMargin: 34 } width: 300; names: ["Wallpapers", "Presets"]; current: root.tab; onPicked: index => root.tab = index }

        Item {
            id: strip
            readonly property real tall: Math.min(root.height * 0.46, 520)
            readonly property real wide: Math.min(tall * 16 / 9, root.width * 0.6)
            readonly property real thin: tall * 0.23
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: tall
            // Held with the pointer it follows, and lands on the card it was thrown at. At either end it gives a little.
            property real shift: 0
            Glide on shift { id: slide; enabled: !hold.active }
            function nudge(way: int): void { shift = -way * 22; again.restart(); }
            Timer { id: again; interval: 70; onTriggered: strip.shift = 0 }
            DragHandler {
                id: hold
                target: null
                yAxis.enabled: false
                property Toss toss: Toss {}
                readonly property real pitch: strip.thin + 14
                onActiveTranslationChanged: if (active) { toss.at(activeTranslation.x, 0); strip.shift = toss.soft(activeTranslation.x, (root.at - root.list.length + 1) * pitch, root.at * pitch); }
                onActiveChanged: {
                    if (active) { toss.start(); return; }
                    toss.stop();
                    const past = strip.shift, to = Math.max(0, Math.min(root.list.length - 1, root.at - Math.round((past + toss.reach(toss.x)) / pitch)));
                    slide.push = toss.x;
                    root.moved = true;
                    root.at = to;
                    strip.shift = 0;
                }
            }
            Label { anchors.centerIn: parent; visible: !root.list.length; text: root.tab ? "No presets" : "No wallpapers"; size: 16; color: Theme.soft }
            Repeater {
                model: ScriptModel { values: root.list; objectProp: "id" }
                Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property int off: index - root.at
                    readonly property bool chosen: off === 0
                    readonly property bool near: Math.abs(off) < 11
                    width: chosen ? strip.wide : strip.thin
                    height: strip.tall
                    x: strip.width / 2 + (chosen ? -strip.wide / 2 : off < 0 ? -strip.wide / 2 + off * (strip.thin + 14) : strip.wide / 2 + 14 + (off - 1) * (strip.thin + 14))
                    visible: near
                    transform: Translate { x: strip.shift }
                    Glide on x { time: 0.26 }
                    Glide on width { time: 0.26 }

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Theme.r(26)
                        color: Theme.card; border { width: Theme.hair; color: Theme.line }
                        // As wide as it gets, so that it doesn't shrink and grow while it opens
                        Image {
                            anchors.centerIn: parent
                            width: strip.wide
                            height: strip.tall
                            source: card.near ? "file://" + (card.modelData.file || Paper.now) : ""
                            sourceSize: Qt.size(960, 0)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            opacity: status === Image.Ready ? 1 : 0
                            Fade on opacity { come: 200 }
                        }
                        Rectangle { anchors.fill: parent; color: "black"; opacity: card.chosen ? 0 : over.hovered ? 0.2 : 0.45; Fade on opacity { come: 200 } }
                        // What a preset makes of a tile
                        Loader { active: card.near && card.modelData.look !== null; anchors { left: parent.left; bottom: parent.bottom; margins: card.chosen ? 26 : 14 } Glide on anchors.margins { time: 0.26 } sourceComponent: FlavorCard { look: card.modelData.look; wide: card.chosen } }
                    }
                    Rectangle { anchors { fill: parent; margins: -5 } radius: Theme.r(31); color: "transparent"; border { width: 2; color: Theme.ink } opacity: card.chosen ? 1 : 0; Fade on opacity { come: 200 } }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: if (card.chosen) root.take(); else root.step(card.off) }
                }
            }
        }
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: strip.bottom; topMargin: 30 }
            spacing: 14
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Title { id: title; text: root.chosen?.name ?? "" }
                Label { visible: text !== ""; anchors.verticalCenter: title.verticalCenter; size: 13; color: Theme.soft; text: !root.chosen?.preset ? "" : root.inUse ? Flavors.edited ? "In use, edited" : "In use" : root.chosen.name in Flavors.drafts ? "Edited" : "" }
            }
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(acts.width, field.width)
                height: 34
                Row {
                    id: acts
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !root.naming
                    spacing: 8
                    Pick { visible: !root.tab; text: "Add"; icon.name: Icons.plus; onClicked: root.add() }
                    Pick { visible: root.inUse && Flavors.edited; text: "Save changes"; highlighted: true; onClicked: Flavors.save() }
                    Pick { visible: root.inUse && Flavors.edited; text: "Undo changes"; icon.name: Icons.undo; onClicked: Flavors.undo() }
                    Pick { visible: root.tab === 1 && (root.inUse || !Flavors.active); text: "Save as new"; icon.name: Icons.plus; onClicked: root.name("new") }
                    Pick { visible: root.tab === 1; text: "Rename"; icon.name: Icons.pen; onClicked: root.name("rename") }
                    Pick { visible: root.list.length > 1; text: "Delete"; icon.name: Icons.close; bad: true; onClicked: root.drop() }
                }
                Field {
                    id: field
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.naming !== ""
                    width: 260
                    height: 34
                    placeholderText: root.naming === "rename" ? "New name" : "Name of the new preset"
                    Keys.onEscapePressed: root.named("")
                    onAccepted: root.named(text)
                }
            }
            Back { anchors.horizontalCenter: parent.horizontalCenter }
        }
    }
}
