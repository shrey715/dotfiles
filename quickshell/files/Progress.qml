pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// How far one job is
Column {
    id: root
    required property var job
    property bool small: false                  // beside the files, where there is little room
    readonly property var at: job.at
    spacing: 7
    Item {
        width: parent.width
        height: 28
        Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - buttons.width - 8; text: root.job.words + (root.small ? "" : root.at?.now ? " " + root.at.now : root.job.files.length === 1 ? " " + Jobs.nameOf(root.job.files[0]) : ""); elide: Text.ElideMiddle; strong: true; size: 13 }
        Row {
            id: buttons
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 4
            Button { visible: ["copy", "move", "delete", "empty"].includes(root.job.kind); size: 26; icon.name: root.job.paused ? Icons.play : Icons.pause; onClicked: root.job.pause(!root.job.paused) }
            Button { size: 26; icon.name: Icons.close; onClicked: root.job.cancel() }
        }
    }
    Rectangle {
        width: parent.width
        height: 5
        radius: Theme.r(3)
        color: Theme.raised
        visible: root.at !== null
        Rectangle { height: parent.height; radius: parent.radius; color: root.job.paused ? Theme.soft : Theme.accent; width: Math.max(height, parent.width * root.job.part); Glide on width { time: 0.2 } }
    }
    Label {
        width: parent.width
        visible: text !== ""
        size: 12
        value: false
        color: Theme.soft
        readonly property var it: root.job
        readonly property string rest: it.paused ? "Paused" : it.left > 90 ? Math.round(it.left / 60) + " min left" : it.left > 2 ? Math.round(it.left) + " s left" : ""
        text: it.flushing ? "Writing the rest to the drive" : !root.at ? "" : root.at.allBytes > 0 ? (root.small && rest ? rest : Files.size(root.at.bytes) + " of " + Files.size(root.at.allBytes) + (it.rate > 1e5 && !it.paused ? ", " + Files.size(it.rate) + "/s" : "") + (rest ? ", " + rest : "")) : root.at.files + (root.at.allFiles ? " of " + root.at.allFiles : "")
    }
}
