pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// What to do with a file that is there already
SheetBody {
    id: root
    readonly property var ask: Jobs.asking?.ask ?? null
    property var last: ({ name: "", from: "", to: "", size: 0, time: 0, thereSize: 0, thereTime: 0, dir: false, same: false })      // it stays readable while this closes
    onAskChanged: if (ask) last = ask
    Component.onCompleted: if (ask) last = ask
    readonly property string where: { const at = last.to.split("/").slice(0, -1); return at.join("/") === Prefs.home ? "Home" : at.pop() || "System"; }
    f: last.dir ? { path: last.to, name: last.name, dir: true, size: 0 } : null
    title: last.dir ? "Merge \"" + last.name + "\"?" : "Replace \"" + last.name + "\"?"
    note: last.dir ? where + " has a folder with this name. You are asked again about files that are in both." : where + " has a file with this name." + (last.same ? " The two seem to be the same." : "")
    bare: last.dir
    yes: last.dir ? "Merge" : "Replace"
    bad: !last.dir
    also: [{ text: "Skip", run: () => Jobs.asking.answer("skip", every.on) }, { text: "Keep both", run: () => Jobs.asking.answer("rename", every.on) }]
    onAccepted: Jobs.asking.answer("replace", every.on)
    onGone: Jobs.asking?.cancel()
    corner: Row {
        height: 34
        spacing: 10
        Switch { id: every; anchors.verticalCenter: parent.verticalCenter; onToggled: on = !on }
        Label { anchors.verticalCenter: parent.verticalCenter; text: "For all"; size: 13; color: every.on ? Theme.ink : Theme.soft }
    }
    // The one that would be kept is on the right, as in the sentence: this replaces that.
    Row {
        visible: !root.last.dir
        width: parent.width
        spacing: 10
        component Side: Rectangle {
            id: side
            property string head
            property string path
            property real size
            property real time
            property bool newer
            property bool larger
            width: (parent.width - 10) / 2
            height: 168
            radius: Theme.r(16)
            color: Theme.card
            Picture { x: 12; y: 12; width: parent.width - 24; height: 78; large: true; f: ({ path: side.path, name: side.path.split("/").pop(), dir: false, size: side.size }) }
            Column {
                x: 14; y: 100
                width: parent.width - 28
                spacing: 3
                Label { width: parent.width; text: side.head; strong: true; size: 13 }
                Label { width: parent.width; text: Files.size(side.size) + (side.larger ? ", larger" : ""); value: false; size: 12; color: side.larger ? Theme.ink : Theme.soft }
                Label { width: parent.width; readonly property date at: new Date(side.time * 1000); text: Qt.formatDateTime(at, at.getFullYear() === new Date().getFullYear() ? "d MMM, HH:mm" : "d MMM yyyy") + (side.newer ? ", newer" : ""); value: false; size: 12; color: side.newer ? Theme.ink : Theme.soft }
            }
        }
        Side { head: "New"; path: root.last.from; size: root.last.size; time: root.last.time; newer: root.last.time > root.last.thereTime; larger: root.last.size > root.last.thereSize }
        Side { head: "There now"; path: root.last.to; size: root.last.thereSize; time: root.last.thereTime; newer: root.last.thereTime > root.last.time; larger: root.last.thereSize > root.last.size }
    }
}
