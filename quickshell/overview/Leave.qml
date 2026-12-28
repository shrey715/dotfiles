pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// Lock, sleep, log out, restart or power off, over everything. Every screen fades, and the one you are on asks.
// The arrows choose, Enter does it. Escape or a click beside them goes back.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "leave"
    readonly property bool asks: on && Ui.screen === monitor
    property bool alive: false             // while it can be seen
    property int at: 0
    readonly property var ways: [
        { name: "Lock", icon: Icons.lock, run: ["systemctl", "--user", "start", "lockscreen.service"] },
        { name: "Sleep", icon: Icons.moon, run: ["systemctl", "suspend"] },
        { name: "Log out", icon: Icons.leave, leave: "logout" },
        { name: "Restart", icon: Icons.again, leave: "reboot" },
        { name: "Power off", icon: Icons.power, leave: "poweroff" }
    ]
    function go(way: var): void { Ui.close(); if (way.leave) Session.leave(way.leave); else Quickshell.execDetached(way.run); }

    visible: alive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "leave"
    WlrLayershell.keyboardFocus: asks ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onOnChanged: if (on) { at = Ui.way; alive = true; row.shown = Ui.screen === monitor; keys.forceActiveFocus(); }

    Item {
        anchors.fill: parent
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.InOutQuad; onRunningChanged: if (!running && !root.on) root.alive = false } }
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.9 }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Ui.close() }
        Item {
            id: keys
            focus: true
            Keys.onPressed: event => {
                const n = root.ways.length, step = ({ [Qt.Key_Left]: n - 1, [Qt.Key_Right]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: n - 1 })[event.key];
                if (step !== undefined) root.at = (root.at + step) % n;
                else if (event.key === Qt.Key_Escape) Ui.close();
                else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat) root.go(root.ways[root.at]);
                else return;
                event.accepted = true;
            }
        }
        Row {
            id: row
            property bool shown: false     // stays while it fades
            readonly property real wide: Math.min(156, (root.width - 80 - spacing * 4) / 5)
            visible: shown
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.on ? 0 : 18
            Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            spacing: 18
            Repeater {
                model: root.ways
                Rectangle {
                    id: way
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.at
                    readonly property color face: on ? Theme.ground : Theme.ink
                    width: row.wide
                    height: width
                    radius: on ? width / 2 : 34
                    color: on ? Theme.accent : Theme.card
                    scale: press.pressed ? 0.95 : 1
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    Column {
                        anchors.centerIn: parent
                        spacing: 14
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; path: way.modelData.icon; size: 34; color: way.face }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: way.modelData.name; strong: true; color: way.face }
                    }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered) root.at = way.index }
                    TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(way.modelData) }
                }
            }
        }
    }
}
