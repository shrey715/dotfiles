pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The weather now and in the next hours. Large, also the next days.
Item {
    required property Item tile
    id: air
    readonly property bool known: Weather.now !== null
    Column {
        visible: !air.known
        anchors.centerIn: parent
        spacing: 12
        Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Icons.partly; size: 30; color: tile.spot.tint ? tile.mark : tile.soft }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Prefs.now.place ? "No connection" : "Choose city"; size: 13; color: tile.soft }
    }
    Item {
        visible: air.known
        width: tile.small ? parent.width : 150
        height: 168
        DotIcon { scheme: tile; face: tile.mark; x: 22; y: 15; path: Weather.now?.icon ?? Icons.partly }
        Row {
            x: 24
            y: 68
            spacing: 5
            Dots { color: tile.ink; text: String(Weather.now?.warm ?? 0); pitch: 6; dot: 5; unlit: 0 }
            Rectangle { width: 9; height: 9; radius: 4.5; color: "transparent"; border { width: 2; color: tile.second } }
        }
        Label { x: 24; y: 126; width: parent.width - 36; text: Weather.days[0] ? Weather.days[0].low + "° / " + Weather.days[0].high + "°" : Weather.now?.word ?? ""; size: 13; color: tile.soft }
    }
    // The next hours
    Row {
        visible: air.known && !tile.small
        anchors { right: parent.right; rightMargin: 24 }
        y: 24
        spacing: 0
        Repeater {
            model: Weather.hours.slice(0, 4)
            Item {
                required property var modelData
                width: 44
                height: 120
                Label { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: modelData.hour.slice(0, 2); size: 12; color: tile.soft }
                DotIcon { scheme: tile; anchors.horizontalCenter: parent.horizontalCenter; y: 36; path: modelData.icon; cells: 13 }
                Label { color: tile.ink; anchors.horizontalCenter: parent.horizontalCenter; y: 102; text: modelData.warm + "°"; size: 13; strong: true }
            }
        }
    }
    // And the next days
    Column {
        visible: air.known && tile.tall
        x: 24
        y: 176
        width: parent.width - 48
        spacing: 9
        Repeater {
            model: tile.tall ? Weather.days.slice(1, 6) : []
            Item {
                id: day
                required property var modelData
                width: parent.width
                height: 20
                Label { anchors.verticalCenter: parent.verticalCenter; text: day.modelData.day; size: 13; color: tile.soft }
                Icon { color: tile.ink; x: 58; anchors.verticalCenter: parent.verticalCenter; path: day.modelData.icon; size: 17 }
                Label { x: 92; anchors.verticalCenter: parent.verticalCenter; text: day.modelData.rain > 20 ? day.modelData.rain + "%" : ""; size: 12; color: tile.soft }
                // From the lowest to the highest, on the scale of the week
                Row {
                    id: span
                    anchors { right: high.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 3
                    readonly property var all: Weather.days.slice(1, 6)
                    readonly property real low: Math.min(...all.map(d => d.low))
                    readonly property real high_: Math.max(...all.map(d => d.high))
                    Repeater { model: 14; Rectangle { required property int index; readonly property real at: span.low + (span.high_ - span.low) * index / 13; width: 4; height: 4; radius: 2; anchors.verticalCenter: parent?.verticalCenter; color: at >= day.modelData.low - 0.5 && at <= day.modelData.high + 0.5 ? tile.mark : Qt.alpha(tile.ink, 0.14) } }
                }
                Label { anchors { right: span.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: day.modelData.low + "°"; size: 13; color: tile.soft }
                Label { color: tile.ink; id: high; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 28; horizontalAlignment: Text.AlignRight; text: day.modelData.high + "°"; size: 13; strong: true }
            }
        }
    }
    Press { onClicked: if (air.known) { Ui.side = 0; Ui.toggle("hub", ""); } else Prefs.visit("Weather") }
}
