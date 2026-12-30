pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// One tab: a folder, or two side by side
Item {
    id: one
    required property var root
    property bool split: false
    // From the side of the tab it was called with
    property real off: 0
    transform: Translate { x: one.off * 60 }
    opacity: 1 - Math.abs(off)
    NumberAnimation { id: come; target: one; property: "off"; to: 0; duration: Theme.t(320); easing.type: Easing.OutQuint }
    function enter(way: int): void { if (!Theme.pace) return; off = way * 0.99; come.restart(); }
    property int side: 0
    readonly property Pane pane: side ? b : a
    function folderOf(s: int): var { return s ? fb : fa; }
    function start(place: string, second: string): void { fa.go(place); if (second) { split = true; fb.go(second); } }
    function other(): var { return side ? fa : fb; }
    function two(): void { if (split) { if (side) fa.jump(fb.place); split = false; side = 0; } else { fb.jump(fa.place); split = true; side = 1; } Qt.callLater(() => pane.focusHere()); }
    component Place: Folder { live: one.visible; hidden: Files.kept.hidden; by: Files.kept.by; down: Files.kept.down; grouped: Files.kept.grouped; places: side_.paths.filter(p => p !== Prefs.home) }
    property var side_: one.root.placesView
    Place { id: fa }
    Place { id: fb; live: one.visible && one.split }
    component Half: Item {
        id: half
        property int which
        property Folder folder
        property alias view: view
        height: one.height
        Crumbs { id: way; x: 4; width: parent.width - 8; place: half.folder.place; full: true; most: one.split ? 3 : 6; opacity: one.side === half.which || !one.split ? 1 : 0.5; onChosen: path => { one.side = half.which; half.folder.go(path); } onAnother: path => one.root.add(path, "", false); onDropped: (urls, path) => { const p = one.root.pointer; view.land(urls, path, p.x, p.y); } }
        Pane {
            id: view
            anchors { left: parent.left; right: parent.right; top: way.bottom; topMargin: 4; bottom: parent.bottom }
            folder: half.folder
            active: one.side === half.which
            first: one.root.key
            wantIcons: Files.kept.icons
            zoom: Files.kept.zoom
            onTouched: one.side = half.which
            onOpened: row => one.root.enter(row)
            onAnother: path => one.root.add(path, "", false)
            onMenu: (row, x, y) => one.root.choices(row, x, y)
            onOffer: (rows, x, y) => menu_.show(rows, x, y)
            onSorted: (by, down) => Files.keep({ by, down })
            onBatch: rows => one.root.batch_.open(rows)
            onTypedHere: text => { one.root.box_.input.forceActiveFocus(); one.root.box_.input.insert(one.root.box_.input.length, text); }
            property var menu_: one.root.menu_
        }
    }
    readonly property alias a: left_.view
    readonly property alias b: right_.view
    // The second side comes in from the right, and the first one makes room.
    property real wide: split ? 1 : 0
    Glide on wide { time: 0.3 }
    clip: true
    Half { id: left_; which: 0; folder: fa; width: one.width - (one.width / 2 + 6) * one.wide }
    Rectangle { visible: one.wide > 0; x: left_.width + 5.5; y: 8; width: 1; height: parent.height - 16; color: Theme.raised; opacity: one.wide }
    Half { id: right_; which: 1; folder: fb; visible: one.wide > 0; x: left_.width + 12; width: one.width / 2 - 6; opacity: one.wide }
}
