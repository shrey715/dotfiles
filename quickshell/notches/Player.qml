import QtQuick
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// What is playing. Also used on the lock screen.
Item {
    id: root
    implicitWidth: Theme.panel
    implicitHeight: 92
    Component.onCompleted: Media.watchers++
    Component.onDestruction: Media.watchers--

    ClippingRectangle {
        id: art
        x: 12
        y: 12
        width: 68
        height: 68
        radius: Media.playing ? 16 : 34
        color: Theme.raised
        Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Icon { anchors.centerIn: parent; path: Icons.note; size: 26; color: Theme.accent }
        Image { anchors.fill: parent; source: Media.cover; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(136, 136) }
    }

    Column {
        anchors { left: art.right; leftMargin: 14; right: keys.left; rightMargin: 8; top: parent.top; topMargin: 15 }
        spacing: 2
        Swap { width: parent.width; words: Media.title || "No media"; size: 15; strong: true }
        Swap { width: parent.width; words: Media.player?.trackArtist ?? ""; size: 13; color: Theme.soft }
    }

    Row {
        id: keys
        anchors { right: parent.right; rightMargin: 12 }
        y: 14
        spacing: 6
        Button { size: 32; icon: Icons.previous; filled: true; enabledHere: Media.player?.canGoPrevious ?? false; onTapped: Media.player.previous() }
        Button { size: 32; icon: Media.playing ? Icons.pause : Icons.play; filled: true; on: true; enabledHere: Media.player?.canTogglePlaying ?? false; onTapped: Media.player.togglePlaying() }
        Button { size: 32; icon: Icons.next; filled: true; enabledHere: Media.player?.canGoNext ?? false; onTapped: Media.player.next() }
    }

    Item {
        anchors { left: art.right; leftMargin: 14; right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 10 }
        height: 16
        DotBar { anchors.verticalCenter: parent.verticalCenter; columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: Theme.second }
        MouseArea {
            anchors.fill: parent
            enabled: Media.player?.canSeek ?? false
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => Media.player.position = mouse.x / width * Media.player.length
        }
    }
}
