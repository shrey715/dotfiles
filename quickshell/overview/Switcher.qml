pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// The windows to choose from while Alt is held.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Recent.shown && Recent.screen === monitor
    property var windows: []           // stays while it fades out
    readonly property int across: Math.min(windows.length, 5, Math.floor((width - 120) / 264))
    onOnChanged: if (on) windows = Recent.windows

    visible: on || board.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "switcher"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle { anchors.fill: parent; color: Theme.ground; opacity: board.opacity * 0.5 }
    MouseArea { anchors.fill: parent; enabled: root.on; onClicked: Recent.stop() }
    Rectangle {
        id: board
        anchors.centerIn: parent
        width: grid.width + 32
        height: Math.min(parent.height - 80, grid.height + 32)
        radius: Theme.r(34)
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        opacity: root.on ? 1 : 0
        scale: root.on ? 1 : 0.97
        clip: true
        Behavior on opacity { NumberAnimation { duration: root.on ? 140 : 110 } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        focus: true
        Keys.onPressed: event => {
            const step = ({ [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_Down]: root.across, [Qt.Key_Up]: -root.across })[event.key];
            if (step) Recent.step(step);
            else if (event.key === Qt.Key_Escape) Recent.stop();
            else if (event.key === Qt.Key_Return) Recent.choose();
        }

        Rectangle {
            readonly property Item it: slots.count ? slots.itemAt(Recent.at) : null
            visible: it !== null
            x: grid.x + (it?.x ?? 0)
            y: grid.y + (it?.y ?? 0)
            width: it?.width ?? 0
            height: it?.height ?? 0
            radius: Theme.r(22)
            color: Theme.raised
            border { width: 2; color: Theme.ink }
            Behavior on x { enabled: root.on; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: root.on; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
        }
        Grid {
            id: grid
            x: 16
            y: 16
            columns: Math.max(1, root.across)
            spacing: 8
            Repeater {
                id: slots
                model: root.windows
                Item {
                    id: slot
                    required property HyprlandToplevel modelData
                    required property int index
                    readonly property bool chosen: index === Recent.at
                    width: 256
                    height: 196
                    Rectangle { anchors { fill: frame; margins: -1 } radius: Theme.r(13); color: "transparent"; border { width: 1; color: "#3a3a38" } }
                    ClippingRectangle {
                        id: frame
                        readonly property real shape: view.sourceSize.width > 0 ? view.sourceSize.width / view.sourceSize.height : 16 / 9
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12 + (138 - height) / 2
                        width: Math.min(232, 138 * shape)
                        height: width / shape
                        radius: Theme.r(12)
                        color: view.hasContent ? "transparent" : Theme.card
                        ScreencopyView { id: view; anchors.fill: parent; captureSource: root.visible ? slot.modelData?.wayland ?? null : null; paintCursor: false }
                        IconImage { anchors.centerIn: parent; visible: !view.hasContent; implicitSize: 48; source: Apps.icon(slot.modelData?.lastIpcObject?.class ?? "") }
                    }
                    Row {
                        x: 14
                        y: 160
                        spacing: 9
                        IconImage { implicitSize: 20; source: Apps.icon(slot.modelData?.lastIpcObject?.class ?? "") }
                        Label { width: slot.width - 58; text: slot.modelData?.title ?? ""; size: 13; strong: slot.chosen; color: slot.chosen ? Theme.ink : Theme.soft }
                    }
                    // Only when it moves, or the pointer would choose the window it happens to be on.
                    HoverHandler { cursorShape: Qt.PointingHandCursor; property point last; onPointChanged: { if (hovered && last.x && (point.position.x !== last.x || point.position.y !== last.y)) Recent.at = slot.index; last = point.position; } }
                    TapHandler { onTapped: { Recent.at = slot.index; Recent.choose(); } }
                }
            }
        }
    }
}
