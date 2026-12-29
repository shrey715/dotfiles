pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// How full the drives are.
Item {
    required property Item tile
    Column {
        x: 28
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 56
        spacing: 13
        Repeater { model: Disks.list.slice(0, 3); Disk { scheme: tile; required property var modelData; width: parent.width; disk: modelData } }
    }
}
