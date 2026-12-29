pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The tiles on the wallpaper, in a grid between the bar and the dock. While you arrange them they can be dragged, a cross
// takes one away, and the button at the bottom gives it another size.
Item {
    id: root
    property bool arranging: false
    property bool live: true
    readonly property int cell: Tiles.cell
    readonly property int gap: Tiles.gap
    readonly property int step: Tiles.step
    width: Tiles.columns * step - gap
    height: Tiles.rows * step - gap
    anchors { centerIn: parent; verticalCenterOffset: 6 }
    scale: Math.min((parent.width - 112) / width, (parent.height - 144) / height, Prefs.now.deskSize * 1.12)

    // The cell under a point, for a tile that is held in its middle
    function under(x: real, y: real, kind: string): point { const [w, h] = Tiles.size(kind); return Qt.point(Math.round((x - (w * step - gap) / 2) / step), Math.round((y - (h * step - gap) / 2) / step)); }

    signal asked(kind: string, x: real, y: real)      // for its menu
    property string held: ""
    property point aim: Qt.point(-1, -1)
    readonly property bool fits: held !== "" && (Tiles.free(held, aim.x, aim.y) || Tiles.twin(held, aim.x, aim.y) !== null)

    Repeater {
        model: root.arranging ? Tiles.columns * Tiles.rows : 0
        Rectangle { required property int index; x: index % Tiles.columns * root.step; y: Math.floor(index / Tiles.columns) * root.step; width: root.cell; height: root.cell; radius: Theme.r(34); color: Qt.alpha(Theme.ground, 0.4); border { width: 1; color: Qt.alpha(Theme.ink, 0.22) } }
    }
    // Where it would land
    Rectangle {
        visible: root.fits
        x: root.aim.x * root.step - 4; y: root.aim.y * root.step - 4
        width: Tiles.size(root.held)[0] * root.step - root.gap + 8; height: Tiles.size(root.held)[1] * root.step - root.gap + 8
        radius: Theme.r(38)
        color: Qt.alpha(Theme.second, 0.14)
        border { width: 1.5; color: Theme.second }
    }
    Repeater {
        // By their kind, so that one stays the same while its place and size change
        model: ScriptModel { values: Tiles.list; objectProp: "kind" }
        Item {
            id: place
            required property var modelData
            readonly property string kind: modelData.kind
            readonly property var spot: Tiles.list.find(t => t.kind === kind) ?? modelData
            x: spot.x * root.step
            y: spot.y * root.step
            width: spot.w * root.step - root.gap
            height: spot.h * root.step - root.gap
            z: drag.active || tile.offX || tile.offY ? 1 : 0
            Glide on x { enabled: root.arranging && !tile.dropping; time: 0.26 }
            Glide on y { enabled: root.arranging && !tile.dropping; time: 0.26 }
            Glide on width { enabled: root.arranging; time: 0.26 }
            Glide on height { enabled: root.arranging; time: 0.26 }

            Tile {
                id: tile
                width: parent.width
                height: parent.height
                kind: place.kind
                spot: place.spot
                onAsked: (x, y) => root.asked(place.kind, x, y)
                across: place.spot.w
                down: place.spot.h
                moving: root.arranging
                live: root.live
                quiet: root.arranging
                // How far it is from its place: while it is dragged, and on the way there after that
                property real offX: 0
                property real offY: 0
                property bool dropping: false
                x: offX
                y: offY
                property bool landing: false
                Glide on offX { id: landX; enabled: tile.landing; time: 0.26 }
                Glide on offY { id: landY; enabled: tile.landing; time: 0.26 }
                scale: drag.active ? 1.03 : 1
                Glide on scale { time: 0.14 }
                // One that is new comes in, and one that is taken away goes out.
                Component.onCompleted: if (root.arranging && root.settled) enter.start()
                ParallelAnimation { id: enter; NumberAnimation { target: tile; property: "opacity"; from: 0; to: 1; duration: Theme.t(220) } NumberAnimation { target: tile; property: "scale"; from: 0.9; to: 1; duration: Theme.t(260); easing.type: Easing.OutCubic } }
                SequentialAnimation {
                    id: leave
                    ParallelAnimation { NumberAnimation { target: tile; property: "opacity"; to: 0; duration: Theme.t(150) } NumberAnimation { target: tile; property: "scale"; to: 0.92; duration: Theme.t(150); easing.type: Easing.InCubic } }
                    ScriptAction { script: Tiles.drop(place.kind) }
                }
                DragHandler {
                    id: drag
                    property Toss toss: Toss {}
                    // The cell it is over, and with some speed the one it is on its way to
                    function aim(x: real, y: real): void { root.aim = root.under(place.x + place.width / 2 + tile.offX + x, place.y + place.height / 2 + tile.offY + y, place.kind); }
                    enabled: root.arranging
                    target: null
                    cursorShape: Qt.ClosedHandCursor
                    onActiveTranslationChanged: {
                        if (!active) return;
                        tile.offX = activeTranslation.x;
                        tile.offY = activeTranslation.y;
                        toss.at(tile.offX, tile.offY);
                        aim(0, 0);
                    }
                    onActiveChanged: {
                        if (active) { tile.landing = false; toss.start(); root.held = place.kind; return; }
                        toss.stop();
                        const thrown = Math.hypot(toss.x, toss.y) > 400;
                        if (thrown) { aim(toss.reach(toss.x), toss.reach(toss.y)); if (!root.fits) aim(0, 0); }
                        const at = root.aim, x = place.x + tile.offX, y = place.y + tile.offY;
                        root.held = "";
                        tile.dropping = true;
                        Tiles.move(place.kind, at.x, at.y);
                        // It is in its new place now, but still seen where you let it go.
                        tile.offX = x - place.x;
                        tile.offY = y - place.y;
                        tile.dropping = false;
                        tile.landing = true;
                        for (const [side, speed] of [[landX, toss.x], [landY, toss.y]]) { side.push = speed; side.bounce = thrown ? 0.15 : 0; }
                        tile.offX = tile.offY = 0;
                    }
                }
                HoverHandler { enabled: root.arranging; cursorShape: Qt.OpenHandCursor }
                component Knob: Rectangle {
                    property alias icon: sign.path
                    property alias size: sign.size
                    signal tapped
                    width: 28; height: 28; radius: 14
                    opacity: root.arranging && !drag.active ? 1 : 0
                    visible: opacity > 0
                    Fade on opacity {}
                    Glide on x { enabled: root.arranging; time: 0.26 }
                    Glide on y { enabled: root.arranging; time: 0.26 }
                    Icon { id: sign; anchors.centerIn: parent; color: Theme.ground }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: parent.tapped() }
                }
                Knob { x: tile.disc ? 10 : -8; y: tile.disc ? 10 : -8; color: Theme.second; icon: Icons.close; size: 11; onTapped: leave.start() }
                // This one stays at the corner while that moves.
                Item {
                    visible: Tiles.kinds[place.kind].sizes.length > 1
                    anchors { right: parent.right; bottom: parent.bottom }
                    Knob { x: tile.disc ? -38 : -20; y: tile.disc ? -38 : -20; color: Theme.ink; icon: Icons.corner; size: 14; onTapped: Tiles.resize(place.kind) }
                }
            }
        }
    }
    // The ones that are there when it opens don't come in one by one.
    property bool settled: false
    Component.onCompleted: Qt.callLater(() => settled = true)
}
