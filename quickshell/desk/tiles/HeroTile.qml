pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// The time on the wallpaper itself, with the day beside it. It can also have a tile behind it, like the others, and always has
// one while you arrange them.
Item {
    id: root
    required property Item tile
    readonly property int pitch: tile.broad ? tile.bare ? 20 : 19 : tile.bare ? 13 : 12
    Dots { id: huge; rolls: true; x: root.tile.bare ? 0 : 24; anchors.verticalCenter: parent.verticalCenter; text: Prefs.clock(root.tile.now); pitch: root.pitch; dot: pitch * 0.84; unlit: 0; color: root.tile.ink; colon: root.tile.second }
    Column {
        anchors { left: huge.right; leftMargin: 26; right: parent.right; rightMargin: 16; bottom: huge.bottom }
        visible: root.tile.broad
        spacing: 4
        Label { width: parent.width; text: Me.greet(root.tile.now); size: 15; color: root.tile.ink; wrapMode: Text.WordWrap }
        Label { text: Qt.formatDate(root.tile.now, "dddd"); size: 15; color: root.tile.soft }
        Label { text: Qt.formatDate(root.tile.now, "d MMMM"); size: 15; color: root.tile.soft }
    }
    Press { onClicked: { Ui.side = 1; Ui.toggle("hub", ""); } }
}
