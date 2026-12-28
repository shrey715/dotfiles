pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// The weather now, over the day, and the days after.
Rectangle {
    id: root
    width: Theme.panel
    height: 196
    radius: Theme.round
    color: Theme.card; border { width: Theme.hair; color: Theme.line }
    Component.onCompleted: if (Date.now() - Weather.asked > 600000) Weather.refresh()

    Dots { id: warm; x: 18; y: 18; text: (Weather.now?.warm ?? "") + ""; pitch: 6; dot: 5; unlit: 0 }
    Rectangle { x: warm.x + warm.width + 5; y: 18; width: 9; height: 9; radius: 4.5; color: "transparent"; border { width: 2; color: Theme.second } }
    Column {
        x: warm.x + warm.width + 30
        y: 20
        Label { text: Weather.now?.word ?? ""; strong: true }
        Label { text: (Weather.place?.name ?? "") + "  ·  feels " + (Weather.now?.feels ?? "") + "°"; size: 12; color: Theme.soft }
    }
    Icon { anchors { right: parent.right; rightMargin: 18 } y: 22; path: Weather.now?.icon ?? ""; size: 32 }

    Row {
        x: 18
        y: 78
        Repeater {
            model: Weather.hours
            Row { required property var modelData; width: (root.width - 36) / 4; spacing: 5; Label { text: modelData.hour; size: 12; color: Theme.soft } Label { text: modelData.warm + "°"; size: 12; strong: true } }
        }
    }
    Rectangle { x: 18; y: 106; width: parent.width - 36; height: 1; color: Theme.raised }
    Row {
        x: 18
        y: 118
        Repeater {
            model: Weather.days.slice(1, 6)
            Column {
                id: day
                required property var modelData
                width: (root.width - 36) / 5
                spacing: 5
                Label { text: day.modelData.day; size: 12; color: Theme.soft }
                Icon { path: day.modelData.icon; size: 18 }
                Label { text: day.modelData.high + "° " + day.modelData.low + "°"; size: 12; strong: true }
            }
        }
    }
}
