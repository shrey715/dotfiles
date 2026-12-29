pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The music as columns of dots.
Item {
    required property Item tile
    readonly property int across: Math.floor((parent.width - 40) / 11)
    Spectre { scheme: tile; visible: Media.playing; anchors.centerIn: parent; watching: tile.live && Media.playing; columns: Math.min(60, parent.across); rows: 11; pitch: 11; dot: 8; unlit: 0.07 }
    // Silence is a line.
    Columns { scheme: tile; visible: !Media.playing; anchors.centerIn: parent; columns: Math.min(60, parent.across); rows: 11; pitch: 11; dot: 8; unlit: 0.07; last: Qt.alpha(tile.mark, 0.45); values: Array(Math.min(60, parent.across)).fill(1 / 11) }
}
