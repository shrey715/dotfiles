pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Apps in two columns, each with its button
Grid {
    id: root
    property var apps: []
    columns: width > 640 ? 2 : 1
    columnSpacing: 22
    Repeater {
        model: ScriptModel { values: root.apps; objectProp: "name" }
        Item {
            id: one
            required property var modelData
            readonly property var it: modelData
            readonly property var from: Store.here(it) ?? it.from[0]
            width: (root.width - (root.columns - 1) * root.columnSpacing) / root.columns
            height: 68
            Rectangle { anchors { fill: parent; leftMargin: -10; rightMargin: -10; topMargin: 1; bottomMargin: 1 } radius: Theme.row(18); color: Theme.raised; opacity: over.hovered ? 0.55 : 0; Fade on opacity {} }
            Face { id: face; anchors.verticalCenter: parent.verticalCenter; icon: one.it.icon; name: one.it.name }
            Column {
                x: 58
                width: parent.width - x - get.width - 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Label { width: parent.width; text: one.it.name; strong: true; value: false }
                Label { width: parent.width; text: one.it.text; size: 12; value: false; color: Theme.soft }
            }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Store.show(one.it) }
            Get { id: get; anchors { right: parent.right; verticalCenter: parent.verticalCenter } name: one.it.name; from: one.from }
        }
    }
}
