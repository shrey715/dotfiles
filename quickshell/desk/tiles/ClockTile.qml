pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The time, a greeting, and the minute as twelve dots. Small, the hours stand on the minutes.
Item {
    required property Item tile
    Column {
        visible: tile.small
        anchors.centerIn: parent
        spacing: 14
        Repeater { model: Prefs.clock(tile.now).padStart(5, "0").split(":"); Dots { rolls: true; required property string modelData; required property int index; color: index ? tile.mark : tile.ink; text: modelData; pitch: 8; dot: 6.5; unlit: 0.08 } }
    }
    Dots { rolls: true; color: tile.ink; visible: !tile.small; anchors.horizontalCenter: parent.horizontalCenter; y: 26; text: Prefs.clock(tile.now); pitch: 12; dot: 10; unlit: 0.07; colon: Qt.alpha(tile.second, tile.now.getSeconds() % 2 ? 0.35 : 1) }
    Item {
        visible: !tile.small
        x: 28
        width: parent.width - 56
        anchors { bottom: parent.bottom; bottomMargin: 18 }
        height: 20
        Label {
            color: tile.ink
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 104
            // With the date in a tile of its own, there is room for a greeting.
            text: Tiles.list.some(t => t.kind === "date") ? Me.greet(tile.now) : Qt.formatDateTime(tile.now, "dddd, d MMMM")
            size: 15
        }
        // The minute, five seconds to a dot
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 4
            Repeater { model: 12; Rectangle { required property int index; readonly property int now: Math.floor(tile.now.getSeconds() / 5); width: 4; height: 4; radius: 2; color: index === now ? tile.second : Qt.alpha(tile.ink, index < now ? 0.8 : 0.16) } }
        }
    }
    Press { onClicked: { Ui.side = 1; Ui.toggle("hub", ""); } }
}
