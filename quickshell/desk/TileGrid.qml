pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// The tiles on the wallpaper, in the corner you chose. While you arrange them they can be dragged, a cross takes one away,
// and the button at the bottom gives it another size.
Item {
    id: root
    property bool arranging: false
    property bool live: true
    readonly property int cell: Tiles.cell
    readonly property int gap: Tiles.gap
    readonly property int step: cell + gap
    implicitWidth: Tiles.columns * step - gap
    implicitHeight: Tiles.rows * step - gap
    x: Tiles.right ? parent.width - width - 56 : 56
    y: Tiles.high ? 72 : parent.height - height - 72
    width: implicitWidth
    height: implicitHeight
    transformOrigin: Tiles.right ? Tiles.high ? Item.TopRight : Item.BottomRight : Tiles.high ? Item.TopLeft : Item.BottomLeft
    scale: Tiles.fit(parent.width, parent.height, implicitWidth, implicitHeight)
    Behavior on x { enabled: root.arranging; NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: root.arranging; NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    // The cell under a point, for a tile that is held in its middle
    function under(x: real, y: real, kind: string): point { const [w, h] = Tiles.size(kind); return Qt.point(Math.round((x - (w * step - gap) / 2) / step), Math.round((y - (h * step - gap) / 2) / step)); }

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
        model: Tiles.list
        Item {
            id: place
            required property var modelData
            readonly property string kind: modelData.kind
            x: modelData.x * root.step
            y: modelData.y * root.step
            width: modelData.w * root.step - root.gap
            height: modelData.h * root.step - root.gap
            z: drag.active ? 1 : 0
            Tile {
                id: tile
                width: parent.width
                height: parent.height
                kind: place.kind
                live: root.live
                quiet: root.arranging
                x: drag.active ? drag.activeTranslation.x : 0
                y: drag.active ? drag.activeTranslation.y : 0
                scale: drag.active ? 1.03 : 1
                Behavior on scale { NumberAnimation { duration: 140 } }
                DragHandler {
                    id: drag
                    enabled: root.arranging
                    target: null
                    cursorShape: Qt.ClosedHandCursor
                    onActiveTranslationChanged: if (active) root.aim = root.under(place.x + place.width / 2 + activeTranslation.x, place.y + place.height / 2 + activeTranslation.y, place.kind)
                    onActiveChanged: {
                        if (active) { root.held = place.kind; return; }
                        const at = root.aim;
                        root.held = "";
                        Tiles.move(place.kind, at.x, at.y);
                    }
                }
                HoverHandler { enabled: root.arranging; cursorShape: Qt.OpenHandCursor }
                Rectangle {
                    visible: root.arranging && !drag.active
                    x: tile.disc ? 10 : -8; y: tile.disc ? 10 : -8
                    width: 28; height: 28; radius: 14
                    color: Theme.second
                    Icon { anchors.centerIn: parent; path: Icons.close; size: 11; color: Theme.ground }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Tiles.drop(place.kind) }
                }
                Rectangle {
                    visible: root.arranging && !drag.active && Tiles.kinds[place.kind].sizes.length > 1
                    x: parent.width - (tile.disc ? 38 : 20); y: parent.height - (tile.disc ? 38 : 20)
                    width: 28; height: 28; radius: 14
                    color: Theme.ink
                    Icon { anchors.centerIn: parent; path: Icons.corner; size: 14; color: Theme.ground }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Tiles.resize(place.kind) }
                }
            }
        }
    }
}
