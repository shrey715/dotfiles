pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// One number as a ring of dots: processor, memory, battery or the phone.
DotRing {
    required property Item tile
    scheme: tile
    id: gauge
    readonly property var phone: Phones.phone
    readonly property bool there: tile.kind !== "phone" || phone !== null && phone.battery >= 0
    readonly property real part: tile.kind === "processor" ? Machine.processor : tile.kind === "memory" ? Machine.memory : tile.kind === "phone" ? (there ? phone.battery / 100 : 0) : Power.percent / 100
    anchors { fill: parent; margins: 13 }
    count: 44
    value: part
    Dots { color: tile.ink; visible: gauge.there; anchors.horizontalCenter: parent.horizontalCenter; y: 47; text: String(Math.round(gauge.part * 100)); pitch: 5; dot: 4; unlit: 0 }
    Icon { visible: !gauge.there; anchors.horizontalCenter: parent.horizontalCenter; y: 48; path: Icons.phone; size: 28; color: tile.spot.tint ? tile.mark : tile.soft }
    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 93; width: Math.min(implicitWidth, 104); text: tile.kind === "phone" ? gauge.there ? gauge.phone.name : "Offline" : Tiles.kinds[tile.kind].name; size: 12; color: tile.soft }
    Press { onClicked: if (tile.kind === "phone") Ui.visit("phone", ""); else if (tile.kind === "battery") Ui.visit("battery", ""); else Load.shown = true }
}
