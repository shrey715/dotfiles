pragma ComponentBehavior: Bound

import QtQuick
import qs

// Names in a row, with a thumb that stretches to the one you pick. `marks` puts a dot on some.
Rectangle {
    id: root
    property var names: []
    property var marks: []
    property int current: 0
    signal picked(index: int)
    height: 40
    radius: Math.max(Theme.r(20), Theme.r(16) + 4)
    color: Theme.card; border { width: Theme.hair; color: Theme.line }
    readonly property real wide: (width - 8) / Math.max(1, names.length)

    Rectangle {
        id: thumb
        property real a: root.current * root.wide
        property real b: a + root.wide
        property bool ahead: true
        x: 4 + a
        y: 4
        width: b - a
        height: 32
        radius: Theme.r(16)
        color: Theme.accent
        Behavior on a { NumberAnimation { duration: thumb.ahead ? 300 : 160; easing.type: Easing.OutCubic } }
        Behavior on b { NumberAnimation { duration: thumb.ahead ? 160 : 300; easing.type: Easing.OutCubic } }
    }
    Repeater {
        model: root.names
        Item {
            id: tab
            required property string modelData
            required property int index
            x: 4 + index * root.wide
            width: root.wide
            height: parent.height
            Label { id: name; anchors.centerIn: parent; text: tab.modelData; size: 13; strong: true; color: tab.index === root.current ? Theme.ground : hover.hovered ? Theme.ink : Theme.soft; Behavior on color { ColorAnimation { duration: Theme.fast } } }
            Rectangle { visible: root.marks[tab.index] ?? false; anchors { left: name.right; leftMargin: 5; verticalCenter: parent.verticalCenter } width: 6; height: 6; radius: 3; color: Theme.second }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { thumb.ahead = tab.index > root.current; root.picked(tab.index); } }
        }
    }
}
