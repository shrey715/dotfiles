pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The words of the song that plays.
Item {
    required property Item tile
    Verse { color: tile.ink; visible: Lyrics.there; x: 22; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44; line: 40; size: 17 }
    Label { visible: !Lyrics.there; anchors.centerIn: parent; text: Media.title ? "No lyrics" : "No media"; size: 15; color: tile.soft }
}
