pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Apps in rows of three that go on to the side
Column {
    id: root
    property string title
    property string kind: ""
    property var apps: []
    visible: apps.length > 2
    width: parent?.width ?? 0
    spacing: 8
    Item {
        width: parent.width
        height: 28
        Label { anchors.verticalCenter: parent.verticalCenter; text: root.title; size: 18; strong: true }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 4
            Pick { visible: root.kind !== ""; anchors.verticalCenter: parent.verticalCenter; height: 28; text: "All"; onClicked: Store.go(root.kind) }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 28; flat: true; icon.name: Icons.back; enabled: view.contentX > 4; onClicked: view.slide(-1) }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 28; flat: true; icon.name: Icons.more; enabled: view.contentX < view.contentWidth - view.width - 4; onClicked: view.slide(1) }
        }
    }
    Flickable {
        id: view
        Free { view: view; onLiveChanged: if (live) roll.stop() }
        readonly property int across: width > 860 ? 3 : width > 560 ? 2 : 1
        readonly property real each: (width - (across - 1) * 24) / across
        function slide(by: int): void { roll.to = Math.max(0, Math.min(contentWidth - width, Math.round(contentX / (each + 24) + by * across) * (each + 24))); roll.restart(); }
        NumberAnimation { id: roll; target: view; property: "contentX"; duration: Theme.t(460); easing.type: Easing.OutQuint }
        width: parent.width
        height: 3 * 68
        contentWidth: columns.width
        clip: true
        flickableDirection: Flickable.HorizontalFlick
        rebound: Settle {}
        Row {
            id: columns
            spacing: 24
            Repeater { model: Math.ceil(root.apps.length / 3); Column { id: column; required property int index; Repeater { model: ScriptModel { values: root.apps.slice(column.index * 3, column.index * 3 + 3); objectProp: "name" } Lockup { required property var modelData; it: modelData; width: view.each } } } }
        }
    }
}
