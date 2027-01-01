pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The top bar while it is arranged. Every piece can be dragged within its notch, to another one, or down and out.
Item {
    id: root
    property string carried: ""              // the piece in the hand, from here or out of the tray
    property var gap: null                   // { side, at }: where it would go
    signal lifted(kind: string, x: real, y: real)
    signal put_down
    signal asked(kind: string, side: string, index: int, x: real, y: real)      // for its menu
    function shift(kind: string, side: string, to: int): void { const next = Prefs.sides[side].filter(k => k !== kind); next.splice(to, 0, kind); store(Object.assign({}, Prefs.sides, { [side]: next })); }
    function send(kind: string, side: string): void { const all = {}; for (const s of ["left", "middle", "right"]) all[s] = Prefs.sides[s].filter(k => k !== kind); all[side].push(kind); store(all); }
    function take(kind: string): void { const was = Prefs.now.barSides; gap = null; put(kind); Undo.offer((names.kinds[kind]?.name ?? kind) + " removed", () => Prefs.set("barSides", was), null); }
    readonly property int tall: 46
    height: tall
    ArrangePiece { id: names; visible: false }
    readonly property var spare: { const used = [...Prefs.sides.left, ...Prefs.sides.middle, ...Prefs.sides.right]; return Prefs.barKinds.filter(k => !used.includes(k)).map(k => ({ kind: k, name: names.kinds[k]?.name ?? k, icon: names.kinds[k]?.icon || ({ workspaces: Icons.grid, title: Icons.window, music: Icons.note, date: Icons.list, clock: Icons.hourglass, battery: Icons.bolt })[k] || "" })); }

    function aim(x: real, y: real): void {
        if (y > 170) { gap = null; return; }
        const side = x < width * 0.33 ? left : x > width * 0.67 ? right : middle;
        gap = { side: side.name, at: side.place(x) };
    }
    function put(kind: string): void {
        const to = gap, all = {};
        gap = null;
        for (const s of ["left", "middle", "right"]) all[s] = Prefs.sides[s].filter(k => k !== kind);
        if (to) all[to.side].splice(to.at, 0, kind);
        store(all);
    }
    function add(kind: string): void {
        const side = ["workspaces", "title"].includes(kind) ? "left" : ["music", "date", "clock", "notices", "weather"].includes(kind) ? "middle" : "right";
        store(Object.assign({}, Prefs.sides, { [side]: [...Prefs.sides[side], kind] }));
    }
    function store(all: var): void {
        if (!Prefs.now.barDate && [...all.left, ...all.middle, ...all.right].includes("date")) Prefs.set("barDate", "ddd d");
        Prefs.set("barSides", all);
    }

    component Side: Notch {
        id: side
        required property string name
        readonly property var list: Prefs.sides[name]
        readonly property int hole: root.gap?.side === name ? root.gap.at : -1
        // How many of the others are left of there
        function place(x: real): int {
            let n = 0;
            for (let i = 0; i < pieces.count; i++) { const it = pieces.itemAt(i); if (it && it.modelData !== root.carried && it.mapToItem(null, it.width - it.own / 2, 0).x < x) n++; }
            return n;
        }
        bodyWidth: Math.max(60, row.width + 20)
        bodyHeight: root.tall
        corner: 20
        Row {
            id: row
            x: 10
            height: root.tall
            Repeater {
                id: pieces
                model: ScriptModel { values: side.list }
                Item {
                    id: one
                    required property string modelData
                    required property int index
                    readonly property bool mine: root.carried === modelData
                    // Its place among the others, and room before it if that is where the carried one goes
                    readonly property int rank: { let n = 0; for (let i = 0; i < index; i++) if (side.list[i] !== root.carried) n++; return n; }
                    readonly property real own: mine ? 0 : piece.width + 6
                    property real room: !mine && side.hole === rank ? 58 : 0
                    Glide on room { enabled: root.carried !== "" }
                    width: own + room
                    height: root.tall
                    Rectangle { visible: one.room > 20; x: 0; anchors.verticalCenter: parent.verticalCenter; width: one.room - 6; height: 32; radius: Theme.knob(32); color: Qt.alpha(Theme.second, 0.16); border { width: 1; color: Theme.second } }
                    ArrangePiece {
                        id: piece
                        x: one.room
                        anchors.verticalCenter: parent.verticalCenter
                        kind: one.modelData
                        opacity: one.mine ? 0 : 1
                        onHoveredChanged: if (hovered) root.pointed = piece; else if (root.pointed === piece) root.pointed = null
                        Component.onDestruction: if (root.pointed === piece) root.pointed = null
                        TapHandler { acceptedButtons: Qt.RightButton; onTapped: point => { const p = piece.mapToItem(null, point.position.x, point.position.y); root.asked(one.modelData, side.name, one.index, p.x, p.y); } }
                        DragHandler {
                            target: null
                            cursorShape: Qt.ClosedHandCursor
                            onCentroidChanged: if (active) root.lifted(one.modelData, centroid.scenePosition.x, centroid.scenePosition.y)
                            onActiveChanged: if (!active) root.put_down()
                        }
                    }
                }
            }
            Item {
                readonly property int others: side.list.filter(k => k !== root.carried).length
                width: side.hole === others ? 58 : 0
                height: root.tall
                Rectangle { visible: parent.width > 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 6; height: 32; radius: Theme.knob(32); color: Qt.alpha(Theme.second, 0.16); border { width: 1; color: Theme.second } }
            }
        }
    }
    Side { id: left; name: "left"; x: Theme.edge }
    Side { id: middle; name: "middle"; anchors.horizontalCenter: parent.horizontalCenter }
    Side { id: right; name: "right"; anchors { right: parent.right; rightMargin: Theme.edge } }

    // What a piece is, under it. Here and not in the piece, because a notch cuts off what is outside of it.
    property ArrangePiece pointed: null
    property string said: ""
    onPointedChanged: if (pointed) { said = pointed.it?.name ?? ""; label.keep = pointed.mapToItem(root, pointed.width / 2, 0).x; }
    Rectangle {
        id: label
        property real keep: 0
        x: Math.max(8, Math.min(root.width - width - 8, keep - width / 2))
        y: root.tall + 10
        width: word.implicitWidth + 24
        height: 30
        radius: Theme.knob(30)
        color: Theme.raised
        border { width: 1; color: Qt.alpha(Theme.ink, 0.22) }
        opacity: root.pointed && !root.carried ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}
        Label { id: word; anchors.centerIn: parent; text: root.said; size: 13; strong: true; value: false }
    }
}
