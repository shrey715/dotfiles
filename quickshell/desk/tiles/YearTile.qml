pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// Every day of the year as a dot, a week to a column, and today in red. Small, it is every week.
Item {
    required property Item tile
    id: grid
    readonly property var start: new Date(tile.now.getFullYear(), 0, 1)
    readonly property int days: Math.round((new Date(tile.now.getFullYear() + 1, 0, 1) - start) / 864e5)
    readonly property int today: Math.floor((new Date(tile.now.getFullYear(), tile.now.getMonth(), tile.now.getDate(), 12) - start) / 864e5)
    readonly property int first: Prefs.now.weekStart < 0 ? Qt.locale().firstDayOfWeek % 7 : Prefs.now.weekStart
    readonly property int before: (start.getDay() - first + 7) % 7
    readonly property real pitch: tile.small ? 14 : (width - 48) / 53
    Label { x: 24; y: 22; text: tile.now.getFullYear(); size: 14; color: tile.soft }
    Label { readonly property int rest: grid.days - grid.today - 1; color: tile.ink; anchors { right: parent.right; rightMargin: 24 } y: 22; text: tile.small ? Math.round((grid.today + 1) / grid.days * 100) + "%" : rest > 1 ? rest + " days left" : rest ? "1 day left" : "Last day"; size: 14; strong: true }
    Repeater {
        model: tile.small ? 52 : grid.days
        Rectangle {
            required property int index
            readonly property int at: tile.small ? Math.min(51, Math.floor(grid.today / 7)) : grid.today
            readonly property int cell: tile.small ? index : index + grid.before
            readonly property int down: tile.small ? 6 : 7
            x: 24 + Math.floor(cell / down) * grid.pitch
            y: (tile.small ? 58 : grid.height - 24 - 7 * grid.pitch) + cell % down * grid.pitch
            width: grid.pitch * 0.72
            height: width
            radius: width / 2
            color: index === at ? tile.second : Qt.alpha(tile.ink, index < at ? 0.9 : 0.16)
        }
    }
    Press { onClicked: { Ui.side = 0; Ui.toggle("hub", ""); } }
}
