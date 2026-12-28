pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// USB drives: how full they are, open and eject.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    Component.onCompleted: Drives.refresh()

    Repeater {
        model: ScriptModel { values: Drives.list; objectProp: "disk" }
        Rectangle {
            id: card
            required property var modelData
            readonly property var it: Drives.list.find(d => d.disk === modelData.disk) ?? modelData
            width: root.width
            height: inner.height + 28
            radius: Theme.round
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            Column {
                id: inner
                x: 16
                y: 14
                width: parent.width - 32
                spacing: 14
                Item {
                    width: parent.width
                    height: 34
                    Icon { anchors.verticalCenter: parent.verticalCenter; path: Icons.usb; size: 20 }
                    Column {
                        x: 34
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 34 - eject.width - 10
                        Label { width: parent.width; text: card.it.name; strong: true }
                        Label { width: parent.width; visible: text !== ""; text: Drives.problem[card.it.disk] ?? ""; size: 12; color: Theme.alert }
                    }
                    Pick { id: eject; anchors { right: parent.right; verticalCenter: parent.verticalCenter } icon: Icons.eject; text: Drives.busy[card.it.disk] ? "Ejecting" : "Eject"; onTapped: Drives.eject(card.it) }
                }
                Repeater {
                    model: card.it.parts
                    Item {
                        id: part
                        required property var modelData
                        width: inner.width
                        height: 40
                        Label { visible: !part.modelData.mount; anchors.verticalCenter: parent.verticalCenter; text: part.modelData.name + "  ·  " + (part.modelData.locked ? "Locked" : Disks.words(part.modelData.size)); size: 13; color: Theme.soft }
                        Disk { visible: part.modelData.mount !== ""; width: parent.width - 76; disk: ({ name: card.it.parts.length > 1 ? part.modelData.name : "", size: part.modelData.size, free: part.modelData.free, used: part.modelData.size ? 1 - part.modelData.free / part.modelData.size : 0 }) }
                        Pick { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Open"; onTapped: { Ui.close(); if (part.modelData.locked) Launch.app(["thunar", "computer:///"], "", ""); else Drives.open(part.modelData); } }
                    }
                }
            }
        }
    }
    Entry { icon: Icons.folder; name: "Open when plugged in"; onTapped: Prefs.set("drivesOpen", !Prefs.now.drivesOpen); side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Prefs.now.drivesOpen; onToggled: Prefs.set("drivesOpen", !on) } }
}
