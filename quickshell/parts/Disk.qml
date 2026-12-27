import QtQuick
import qs
import qs.services

// One drive: how full it is, and how much is free.
Item {
    id: root
    property var disk
    readonly property bool full: (disk?.used ?? 0) > 0.9
    implicitHeight: 40

    Label { text: root.disk?.name ?? ""; size: 13; strong: true; width: parent.width / 2 }
    Label { anchors.right: parent.right; text: Disks.words(root.disk?.free ?? 0) + " free of " + Disks.words(root.disk?.size ?? 0); size: 12; color: root.full ? Theme.alert : Theme.soft }
    DotBar { y: 22; columns: Math.floor(root.width / pitch); rows: 2; value: root.disk?.used ?? 0; color: root.full ? Theme.alert : Theme.ink; last: Theme.second }
}
