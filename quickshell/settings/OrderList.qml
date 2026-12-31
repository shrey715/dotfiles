pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts

// Things in an order you choose, each of them on or off.
Column {
    id: root
    property var all: []             // { key, name, icon }
    property var order: []           // keys, the ones that are off as well
    property var off: []
    signal moved(order: var)
    signal flipped(key: string)
    width: parent?.width ?? 0
    Repeater {
        model: ScriptModel { values: root.order.filter(k => root.all.some(a => a.key === k)) }
        Line {
            id: one
            required property string modelData
            required property int index
            readonly property var it: root.all.find(a => a.key === modelData)
            function shift(by: int): void { const next = root.order.filter(k => root.all.some(a => a.key === k)); next.splice(index + by, 0, next.splice(index, 1)[0]); root.moved(next); }
            name: "       " + it.name
            Icon { parent: one; x: 12; anchors.verticalCenter: parent.verticalCenter; path: one.it.icon; size: 17; color: root.off.includes(one.modelData) ? Theme.soft : Theme.ink }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.up; enabled: one.index > 0; onClicked: one.shift(-1) }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.down; enabled: one.index < root.order.length - 1; onClicked: one.shift(1) }
            Switch { anchors.verticalCenter: parent.verticalCenter; on: !root.off.includes(one.modelData); onToggled: root.flipped(one.modelData) }
        }
    }
}
