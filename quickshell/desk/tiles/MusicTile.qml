pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// What is playing. Small, only the record: a click plays or pauses it.
Item {
    required property Item tile
    id: tune
    readonly property bool there: Media.player !== null
    component Cover: Item {
        Halftone { scheme: tile; face: tile.mark; anchors.fill: parent; visible: Media.cover !== ""; cells: tile.tall ? 37 : 27; picture: Media.cover; spinning: Media.playing && tile.live }
        DotRing { scheme: tile; visible: Media.cover === ""; anchors.fill: parent; count: 36; dot: 4; value: 0.01; Icon { anchors.centerIn: parent; path: Icons.note; size: 28; color: tile.soft } }
    }
    component Keys: Row {
        spacing: 6
        Button { scheme: tile; size: 34; icon.name: Icons.previous; filled: true; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
        Button { scheme: tile; size: 34; icon.name: Media.playing ? Icons.pause : Icons.play; filled: true; on: tune.there; enabled: Media.player?.canTogglePlaying ?? false; onClicked: Media.player.togglePlaying() }
        Button { scheme: tile; size: 34; icon.name: Icons.next; filled: true; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
    }
    // Small: the record, and a click plays or pauses it
    Cover { visible: tile.small; anchors { fill: parent; margins: 16 } }
    Press { visible: tile.small && tune.there; onClicked: Media.player.togglePlaying() }

    Cover { id: disc; visible: !tile.small && !tile.tall; x: 18; anchors.verticalCenter: parent.verticalCenter; width: parent.height - 36; height: width }
    Label { visible: !tune.there && !tile.small && !tile.tall; anchors { left: disc.right; leftMargin: 22; verticalCenter: parent.verticalCenter } text: "No media"; size: 15; color: tile.soft }
    Column {
        visible: tune.there && !tile.small && !tile.tall
        anchors { left: disc.right; leftMargin: 20; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
        spacing: 3
        Label { color: tile.ink; width: parent.width; text: Media.title; size: 16; strong: true }
        Label { visible: text !== ""; width: parent.width; text: Media.player?.trackArtist ?? ""; size: 13; color: tile.soft }
        Item { width: 1; height: 7 }
        DotBar { scheme: tile; columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: tile.second }
        Item { width: 1; height: 8 }
        Keys {}
    }
    // Large: the record above, and the words of the song or its sound under it
    Column {
        visible: tile.tall
        anchors.horizontalCenter: parent.horizontalCenter
        y: 24
        width: parent.width - 48
        spacing: 4
        Cover { anchors.horizontalCenter: parent.horizontalCenter; width: 158; height: 158 }
        Item { width: 1; height: 6 }
        Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: Media.title || "No media"; size: 16; strong: true; color: tune.there ? tile.ink : tile.soft }
        Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: Media.player?.trackArtist ?? ""; size: 13; color: tile.soft }
        Item { width: 1; height: 4 }
        DotBar { scheme: tile; visible: tune.there; columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: tile.second }
        Item { width: 1; height: 6 }
        Keys { visible: tune.there; anchors.horizontalCenter: parent.horizontalCenter }
    }
}
