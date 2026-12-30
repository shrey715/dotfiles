pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts

// Choices that each show what they look like: [{ text, draw, on, run }], where `draw` is a Component for the middle of the picture.
Item {
    id: root
    property var values: []
    property real most: 176
    readonly property real each: Math.min(most, (width - spacing * (values.length - 1)) / Math.max(1, values.length))
    width: parent?.width ?? 0
    readonly property int spacing: 12
    height: 4 + frameHigh + 28 + 8
    readonly property real frameHigh: Math.round(Math.min(each, 176) * 0.5)
    readonly property int at: values.findIndex(v => v.on)
    // The ring glides to what is chosen next.
    Rectangle { x: Math.max(0, root.at) * (root.each + root.spacing) - 3; y: 1; width: root.each + 6; height: root.frameHigh + 6; radius: Theme.pic(14) + 3; color: "transparent"; border { width: 2; color: Theme.second } opacity: root.at >= 0 ? 1 : 0; Glide on x { time: 0.28 } Fade on opacity {} }
    Row {
    y: 4
    spacing: root.spacing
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
            Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } width: Math.min(implicitWidth, parent.width); text: one.modelData.text; size: 13; strong: one.modelData.on; color: one.modelData.on ? Theme.ink : Theme.soft }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: one.modelData.run() }
        }
    }
}
}
