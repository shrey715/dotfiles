pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs
import qs.services

Rectangle {
    id: root

    property color ground: "transparent"
    property color ink: Theme.ink
    property color accent: Theme.accent
    property color alert: Theme.alert
    property int cell: 28
    property string monitor: ""

    // Special workspaces are named "special:something".
    readonly property var spaces: Hyprland.workspaces.values.filter(w => !w.name.startsWith("special") && (!root.monitor || w.monitor?.name === root.monitor))
    readonly property int current: spaces.findIndex(w => w.focused)

    implicitWidth: row.width + 8
    implicitHeight: Theme.bar
    radius: height / 2
    color: ground

    // The mark stretches to the next one, and then lets go of the last.
    Rectangle {
        id: mark
        readonly property Item it: list.count > root.current && root.current >= 0 ? list.itemAt(root.current) : null
        property real first: 4 + (it?.x ?? 0)
        property real last: first + (it?.width ?? root.cell)
        property bool ahead: true
        property int was: 0
        Connections { target: root; function onCurrentChanged(): void { mark.ahead = root.current > mark.was; mark.was = root.current; } }
        visible: it !== null
        x: first
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(26, last - first)
        height: 26
        radius: Theme.r(13)
        color: root.accent
        Behavior on first { NumberAnimation { duration: mark.ahead ? 300 : 140; easing.type: Easing.OutCubic } }
        Behavior on last { NumberAnimation { duration: mark.ahead ? 140 : 300; easing.type: Easing.OutCubic } }
    }

    Row {
        id: row
        x: 4

        Repeater {
            id: list
            model: root.spaces

            Item {
                id: space
                required property HyprlandWorkspace modelData
                required property int index

                width: Math.max(root.cell, label.implicitWidth + 16)
                height: root.height

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: Prefs.now.spaceNames[space.modelData.name] || space.modelData.name
                    color: space.modelData.focused ? Theme.ground : space.modelData.urgent ? root.alert : root.ink
                    opacity: space.modelData.focused || space.modelData.urgent || hover.hovered ? 1 : 0.6
                    font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }

                    Behavior on color { ColorAnimation { duration: 140 } }
                }
                HoverHandler { id: hover }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: space.modelData.activate() }
            }
        }
    }
}
