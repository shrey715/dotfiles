pragma ComponentBehavior: Bound

import QtQuick
import qs

// The pieces of one notch, for a Row. A thin line sets the media, the battery and the power button apart from what is next to
// them, as long as there is something.
Repeater {
    id: root
    property string monitor
    property bool sits: true

    Row {
        id: cell
        required property string modelData
        required property int index
        readonly property bool shown: piece.item?.wanted ?? true
        readonly property bool parted: {
            for (let i = index - 1; i >= 0; i--) { const before = root.itemAt(i); if (before?.shown) return ["music", "battery", "power"].includes(modelData) || before.modelData === "music"; }
            return false;
        }
        visible: shown
        height: Theme.bar
        // In the middle of the gap you see: icons bring some room of their own, the digits of the battery don't.
        Item { visible: cell.parted; width: 13; height: Theme.bar; Rectangle { x: cell.modelData === "power" ? 9 : 4; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 14; color: Theme.mix(0.3) } }
        BarPiece { id: piece; kind: cell.modelData; monitor: root.monitor; sits: root.sits }
    }
}
