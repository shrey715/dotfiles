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
        Halftone { anchors.fill: parent; visible: Media.cover !== ""; cells: tile.tall ? 37 : 27; picture: Media.cover; spinning: Media.playing && tile.live }
        DotRing { visible: Media.cover === ""; anchors.fill: parent; count: 36; dot: 4; value: 0; Icon { anchors.centerIn: parent; path: Icons.note; size: 28; color: Theme.soft } }
    }
    component Keys: Row {
        spacing: 6
        Button { size: 34; icon: Icons.previous; filled: true; enabledHere: Media.player?.canGoPrevious ?? false; onTapped: Media.player.previous() }
        Button { size: 34; icon: Media.playing ? Icons.pause : Icons.play; filled: true; on: tune.there; enabledHere: Media.player?.canTogglePlaying ?? false; onTapped: Media.player.togglePlaying() }
        Button { size: 34; icon: Icons.next; filled: true; enabledHere: Media.player?.canGoNext ?? false; onTapped: Media.player.next() }
    }
    // Small: the record, and a click plays or pauses it
    Cover { visible: tile.small; anchors { fill: parent; margins: 16 } }
    Press { visible: tile.small && tune.there; onClicked: Media.player.togglePlaying() }

    Cover { id: disc; visible: !tile.small && !tile.tall; x: 18; anchors.verticalCenter: parent.verticalCenter; width: parent.height - 36; height: width }
    Label { visible: !tune.there && !tile.small && !tile.tall; anchors { left: disc.right; leftMargin: 22; verticalCenter: parent.verticalCenter } text: "No media"; size: 15; color: Theme.soft }
    Column {
        visible: tune.there && !tile.small && !tile.tall
        anchors { left: disc.right; leftMargin: 20; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
        spacing: 3
        Label { width: parent.width; text: Media.title; size: 16; strong: true }
        Label { visible: text !== ""; width: parent.width; text: Media.player?.trackArtist ?? ""; size: 13; color: Theme.soft }
        Item { width: 1; height: 7 }
        DotBar { columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: Theme.second }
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
        Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: Media.title || "No media"; size: 16; strong: true; color: tune.there ? Theme.ink : Theme.soft }
        Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: Media.player?.trackArtist ?? ""; size: 13; color: Theme.soft }
        Item { width: 1; height: 4 }
        DotBar { visible: tune.there; columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: Theme.second }
        Item { width: 1; height: 6 }
        Keys { visible: tune.there; anchors.horizontalCenter: parent.horizontalCenter }
    }
}
