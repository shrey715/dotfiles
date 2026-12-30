pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts

// Choices drawn as a small screen with windows: [{ text, windows, gap, edge, corner, on, run }]. A window is [x, y, width, height]
// in parts of the screen, and may reach past it. The first one is the one you are in.
Row {
    id: root
    property var values: []
    readonly property real each: (width - spacing * (values.length - 1)) / Math.max(1, values.length)
    width: parent?.width ?? 0
    spacing: 10
    topPadding: 4
    bottomPadding: 8
    Repeater {
        model: root.values
        Item {
            id: one
            required property var modelData
            readonly property bool on: modelData.on
            width: root.each
            height: screen.height + 28
            Rectangle {
                id: screen
                readonly property real edge: one.modelData.edge ?? 4
                width: parent.width
                height: Math.round(width * 0.58)
                radius: Theme.pic(14)
                color: over.hovered ? Theme.mix(0.2) : Theme.raised
                clip: true
                scale: press.pressed ? 0.97 : 1
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Glide on scale { time: 0.14 }
                Item {
                    id: inside
                    anchors { fill: parent; margins: 6 + screen.edge }
                    Repeater {
                        model: one.modelData.windows
                        Rectangle {
                            required property var modelData
                            required property int index
                            readonly property real gap: (one.modelData.gap ?? 3) / 2
                            // No gap beside the edge of the screen: that has one of its own.
                            readonly property real fromLeft: modelData[0] > 0 ? gap : 0
                            readonly property real fromTop: modelData[1] > 0 ? gap : 0
                            x: modelData[0] * inside.width + fromLeft
                            y: modelData[1] * inside.height + fromTop
                            width: modelData[2] * inside.width - fromLeft - (modelData[0] + modelData[2] < 0.99 ? gap : 0)
                            height: modelData[3] * inside.height - fromTop - (modelData[1] + modelData[3] < 0.99 ? gap : 0)
                            radius: one.modelData.corner ?? 3
                            color: index ? Theme.mix(0.36) : one.on ? Theme.ink : Theme.mix(0.62)
                            Behavior on color { ColorAnimation { duration: Theme.fast } }
                        }
                    }
                }
            }
            Rectangle { anchors { fill: screen; margins: -3 } radius: Theme.pic(14) + 3; color: "transparent"; border { width: 2; color: Theme.second } opacity: one.on ? 1 : 0; Fade on opacity {} }
            Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } width: Math.min(implicitWidth, parent.width); text: one.modelData.text; size: 13; strong: one.on; color: one.on ? Theme.ink : Theme.soft }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: one.modelData.run() }
        }
    }
}
