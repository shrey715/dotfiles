pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    Group {
        visible: Prefs.now.place !== null
        Line {
            name: Prefs.now.place?.name ?? ""
            Label { anchors.verticalCenter: parent.verticalCenter; text: Weather.now ? Weather.now.warm + "°  " + Weather.now.word : ""; color: Theme.soft }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: Prefs.set("place", null) }
        }
    }
    Group {
        Field { id: search; width: parent.width; placeholderText: "City"; onTextChanged: Weather.find(text) }
        Repeater {
            model: ScriptModel { values: search.text.trim().length > 1 ? Weather.places : [] }
            Rectangle {
                Press { text: row.modelData.name; onClicked: { Prefs.set("place", { name: row.modelData.name, x: row.modelData.x, y: row.modelData.y }); search.text = ""; } }
                id: row
                required property var modelData
                width: parent.width
                height: 46
                radius: Theme.row(14)
                color: hover.hovered ? Theme.raised : "transparent"
                Label { x: 14; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; strong: true }
                Label { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: row.modelData.more; size: 13; color: Theme.soft }
                HoverHandler { id: hover }
            }
        }
    }
}
