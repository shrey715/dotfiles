pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts

// Choices that each show what they look like: [{ text, draw, on, run }], where `draw` is a Component for the middle of the picture.
Row {
    id: root
    property var values: []
    property real most: 176
    readonly property real each: Math.min(most, (width - spacing * (values.length - 1)) / Math.max(1, values.length))
    width: parent?.width ?? 0
    spacing: 12
    topPadding: 4
    bottomPadding: 8
    Repeater {
        model: root.values
        Item {
            id: one
            required property var modelData
            width: root.each
            height: frame.height + 28
            Rectangle {
                id: frame
                width: parent.width
                height: Math.round(Math.min(width, 176) * 0.5)
                radius: Theme.pic(14)
                color: over.hovered ? Theme.mix(0.2) : Theme.raised
                scale: press.pressed ? 0.97 : 1
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Glide on scale { time: 0.14 }
                Loader { anchors.centerIn: parent; sourceComponent: one.modelData.draw }
            }
            Rectangle { anchors { fill: frame; margins: -3 } radius: Theme.pic(14) + 3; color: "transparent"; border { width: 2; color: Theme.second } opacity: one.modelData.on ? 1 : 0; Fade on opacity {} }
            Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } width: Math.min(implicitWidth, parent.width); text: one.modelData.text; size: 13; strong: one.modelData.on; color: one.modelData.on ? Theme.ink : Theme.soft }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: one.modelData.run() }
        }
    }
}
