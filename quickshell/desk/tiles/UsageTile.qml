pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// How long the computer was used today, and on the six days before.
Item {
    required property Item tile
    id: used
    readonly property var week: { Usage.days; return [6, 5, 4, 3, 2, 1, 0].map(i => { const d = new Date(tile.now); d.setDate(d.getDate() - i); return { sum: Usage.sum(Qt.formatDate(d, "yyyy-MM-dd")), name: Qt.formatDate(d, "ddd").slice(0, 1) }; }); }
    readonly property real most: Math.max(3600, ...week.map(d => d.sum))
    readonly property int minutes: Math.round(week[6].sum / 60)
    Label { x: 24; y: 22; text: "Screen time"; size: 14; color: tile.soft }
    Dots { color: tile.ink; x: 24; y: 58; text: Math.floor(used.minutes / 60) + ":" + String(used.minutes % 60).padStart(2, "0"); pitch: tile.small ? 6 : 7; dot: tile.small ? 5 : 6; unlit: 0; colon: tile.second }
    Label { x: 24; anchors { bottom: parent.bottom; bottomMargin: 22 } text: "Today"; size: 13; color: tile.soft }
    Row {
        visible: !tile.small
        anchors { right: parent.right; rightMargin: 26; bottom: parent.bottom; bottomMargin: 20 }
        spacing: 10
        Repeater {
            model: used.week
            Column {
                id: one
                required property var modelData
                required property int index
                spacing: 7
                Column {
                    spacing: 3
                    Repeater { model: 12; Rectangle { required property int index; readonly property bool lit: 12 - index <= Math.round(one.modelData.sum / used.most * 12); width: 6; height: 6; radius: 3; color: !lit ? Qt.alpha(tile.ink, 0.1) : one.index === 6 ? tile.second : tile.ink } }
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: one.modelData.name; size: 11; color: tile.soft }
            }
        }
    }
    Press { onClicked: Prefs.visit("Screen time") }
}
