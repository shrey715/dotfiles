import QtQuick
import qs
import qs.services

// One drive: how full it is, and how much is free.
Item {
    id: root
    property var scheme: Theme         // or a desktop tile, which has colors of its own
    property var disk
    readonly property bool full: (disk?.used ?? 0) > 0.9
    implicitHeight: 40

    Label { text: root.disk?.name ?? ""; size: 13; strong: true; color: root.scheme.ink; width: parent.width / 2 }
    Label { anchors.right: parent.right; text: Disks.words(root.disk?.free ?? 0) + " free of " + Disks.words(root.disk?.size ?? 0); size: 12; color: root.full ? root.scheme.alert : root.scheme.soft }
    DotBar { y: 22; scheme: root.scheme; columns: Math.floor(root.width / pitch); rows: 2; value: root.disk?.used ?? 0; color: root.full ? root.scheme.alert : root.scheme.ink; last: root.scheme.second }
}
