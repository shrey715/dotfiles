pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// What is next in the calendar.
Item {
    required property Item tile
    readonly property var list: Agenda.ahead(tile.now, tile.tall ? 7 : 3)
    Column {
        x: 26
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 52
        spacing: 12
        Row {
            visible: !parent.parent.list.length
            spacing: 10
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 3.5; color: tile.second }
            Label { text: "No events"; size: 15; color: tile.soft }
        }
        Repeater {
            model: parent.parent.list
            Item {
                id: event
                required property var modelData
                required property int index
                readonly property var from: new Date(modelData.from)
                width: parent.width
                height: 34
                // The next one is marked.
                Rectangle { visible: event.index === 0; x: -14; anchors.verticalCenter: parent.verticalCenter; width: 5; height: 5; radius: 2.5; color: tile.second }
                Label { width: 74; anchors.verticalCenter: parent.verticalCenter; text: event.from.toDateString() !== tile.now.toDateString() ? Qt.formatDate(event.from, "ddd d") : event.modelData.day ? "Today" : Prefs.clock(event.from); size: 13; color: tile.soft }
                Label { color: tile.ink; x: 82; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; text: event.modelData.title; size: 14; strong: true }
            }
        }
    }
    Press { onClicked: { Ui.side = 0; Ui.toggle("hub", ""); } }
}
