pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// The time on the wallpaper itself, with the day beside it.
Item {
    required property Item tile
    readonly property color face: Walls.ink
    Dots { id: huge; y: 12; text: Prefs.clock(tile.now); pitch: tile.width < 400 ? 13 : 20; dot: pitch * 0.84; unlit: 0; color: parent.face; colon: Theme.second }
    Column {
        anchors { left: huge.right; leftMargin: 28; right: parent.right; bottom: huge.bottom }
        visible: tile.width > 400
        spacing: 4
        Label { width: parent.width; text: Me.greet(tile.now); size: 15; color: huge.color; wrapMode: Text.WordWrap }
        Label { text: Qt.formatDate(tile.now, "dddd"); size: 15; color: Qt.alpha(huge.color, 0.75) }
        Label { text: Qt.formatDate(tile.now, "d MMMM"); size: 15; color: Qt.alpha(huge.color, 0.75) }
    }
    Press { onClicked: { Ui.side = 1; Ui.toggle("hub", ""); } }
}
