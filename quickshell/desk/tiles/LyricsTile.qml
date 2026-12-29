pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The words of the song that plays.
Item {
    required property Item tile
    Verse { color: tile.ink; now: tile.mark; visible: Lyrics.there; x: 22; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44; line: 40; size: 17 }
    Row {
        visible: !Lyrics.there
        anchors.centerIn: parent
        spacing: 10
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 3.5; color: tile.second }
        Label { text: Media.title ? "No lyrics" : "No media"; size: 15; color: tile.soft }
    }
}
