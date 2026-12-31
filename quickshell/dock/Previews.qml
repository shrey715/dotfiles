pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// What the windows of an app look like, while the pointer is on its icon.
Row {
    id: root
    property var entry
    property var windows: []
    signal done
    spacing: 8
    Repeater {
        model: ScriptModel { values: root.windows.slice(0, 5) }
        Rectangle {
            id: one
            required property var modelData
            width: 232
            height: 172
            radius: Theme.r(18)
            color: over.hovered ? Theme.raised : Theme.card
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            ClippingRectangle {
                readonly property real shape: view.sourceSize.width > 0 ? view.sourceSize.width / view.sourceSize.height : 16 / 9
                anchors.horizontalCenter: parent.horizontalCenter
                y: 38 + (124 - height) / 2
                width: Math.min(212, 124 * shape)
                height: width / shape
                radius: Theme.pic(11)
                color: view.hasContent ? "transparent" : Theme.raised
                ScreencopyView { id: view; anchors.fill: parent; captureSource: one.modelData; live: over.hovered; paintCursor: false }
                IconImage { anchors.centerIn: parent; visible: !view.hasContent; implicitSize: 44; source: Apps.picture(root.entry?.icon ?? "") }
            }
            Label { x: 14; y: 10; width: parent.width - 52; text: one.modelData.title || root.entry?.name || ""; size: 12; strong: one.modelData.activated; color: one.modelData.activated ? Theme.ink : Theme.soft }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { acceptedButtons: Qt.LeftButton; onTapped: { Tasks.show(one.modelData); root.done(); } }
            TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: one.modelData.close() }
            Button { anchors { right: parent.right; rightMargin: 6 } y: 5; size: 26; icon.name: Icons.close; opacity: over.hovered ? 1 : 0; onClicked: one.modelData.close() }
        }
    }
}
