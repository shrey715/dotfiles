pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Your picture in dots.
Item {
    required property Item tile
    Halftone { scheme: tile; face: tile.mark; anchors { fill: parent; margins: tile.small ? 12 : 26 } cells: tile.small ? 30 : 60; picture: Tiles.picture } Press { onClicked: Tiles.choose() }
}
