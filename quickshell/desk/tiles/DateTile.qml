pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The day and where it is in the week. Large, the whole month.
Item {
    required property Item tile
    id: today
    readonly property int first: Prefs.now.weekStart < 0 ? Qt.locale().firstDayOfWeek % 7 : Prefs.now.weekStart
    readonly property int at: (tile.now.getDay() - first + 7) % 7
    readonly property int before: (new Date(tile.now.getFullYear(), tile.now.getMonth(), 1).getDay() - first + 7) % 7
    readonly property int days: new Date(tile.now.getFullYear(), tile.now.getMonth() + 1, 0).getDate()
    Label { x: 24; y: 22; text: Qt.formatDate(tile.now, tile.small ? "dddd" : "MMMM"); size: 14; color: tile.filled ? Theme.ground : Theme.soft }
    Dots { visible: tile.small; x: 24; y: 54; text: Qt.formatDate(tile.now, "dd"); pitch: 8; dot: 7; unlit: 0.07; color: tile.filled ? Theme.ground : Theme.ink }
    // The week, with today in red
    Row {
        visible: tile.small
        x: 24
        anchors { bottom: parent.bottom; bottomMargin: 26 }
        spacing: (parent.width - 48 - 7 * 7) / 6
        Repeater { model: 7; Rectangle { required property int index; width: 7; height: 7; radius: 3.5; readonly property color face: tile.filled ? Theme.ground : Theme.ink; color: index === today.at ? tile.filled ? Theme.ink : Theme.second : index < today.at ? face : Qt.alpha(face, 0.22) } }
    }
    // The month
    Dots { visible: !tile.small; anchors { right: parent.right; rightMargin: 24 } y: 22; text: Qt.formatDate(tile.now, "dd"); pitch: 4; dot: 3; unlit: 0 }
    Grid {
        visible: !tile.small
        x: 18
        y: 68
        columns: 7
        Repeater {
            model: tile.small ? 0 : 7
            Label { required property int index; width: (today.width - 36) / 7; height: 30; horizontalAlignment: Text.AlignHCenter; text: Qt.locale().dayName((index + today.first) % 7, Locale.ShortFormat).slice(0, 2); size: 12; color: Theme.soft }
        }
        Repeater {
            model: tile.small ? 0 : today.before + today.days
            Item {
                id: cell
                required property int index
                readonly property int date: index - today.before + 1
                readonly property bool on: date === tile.now.getDate()
                width: (today.width - 36) / 7
                height: 38
                Rectangle { visible: cell.on; anchors.centerIn: parent; width: 32; height: 32; radius: 16; color: Theme.second }
                Label { anchors.centerIn: parent; visible: cell.date > 0; text: cell.date; size: 14; value: true; strong: cell.on; color: cell.on ? Theme.ground : cell.date < tile.now.getDate() ? Qt.alpha(Theme.ink, 0.38) : Theme.ink }
            }
        }
    }
    Press { onClicked: { Ui.side = 0; Ui.toggle("hub", ""); } }
}
