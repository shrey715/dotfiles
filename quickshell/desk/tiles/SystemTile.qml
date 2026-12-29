pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Processor, memory and battery as three rings.
Item {
    required property Item tile
    Row {
        anchors.centerIn: parent
        spacing: 12
        Repeater {
            model: [["Processor", () => Machine.processor], ["Memory", () => Machine.memory], Power.present ? ["Battery", () => Power.percent / 100] : ["Storage", () => Disks.list[0]?.used ?? 0]]
            Column {
                id: one
                required property var modelData
                readonly property real part: modelData[1]()
                spacing: 9
                DotRing {
                    scheme: tile
                    width: 90; height: 90
                    count: 32
                    dot: 4
                    value: one.part
                    Dots { color: tile.ink; anchors.centerIn: parent; text: String(Math.round(one.part * 100)); pitch: 4; dot: 3; unlit: 0 }
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: one.modelData[0]; size: 12; color: tile.soft }
            }
        }
    }
    Press { onClicked: Load.shown = true }
}
