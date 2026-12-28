pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.parts

// The menu of an app in the tray, as the app offers it, with the menus inside it.
Column {
    id: root
    readonly property SystemTrayItem item: Ui.tray
    property var path: []                 // the entries that were gone into
    readonly property var here: path[path.length - 1] ?? null
    readonly property string app: {
        const name = item?.tooltipTitle || item?.title || item?.id || "";
        return name.replace(/[-_](taskbar|tray|indicator|client)$/i, "").replace(/^./, c => c.toUpperCase());
    }
    width: 280
    spacing: 4

    // Every level stays open while one inside it is shown. An app drops the entries of a menu that is closed.
    Instantiator {
        id: levels
        model: root.path.length + 1
        QsMenuOpener { required property int index; menu: (index ? root.path[index - 1] : root.item?.menu) ?? null }
    }
    property int made: 0                  // so `rows` looks again when a level is added
    Connections { target: levels; function onObjectAdded(): void { root.made++; } function onObjectRemoved(): void { root.made++; } }
    readonly property var rows: made >= 0 ? levels.objectAt(path.length)?.children ?? null : null
    onItemChanged: path = []

    Item {
        width: parent.width
        height: 44
        IconImage { x: 10; anchors.verticalCenter: parent.verticalCenter; visible: !root.here; implicitSize: 24; source: root.item?.icon ?? "" }
        Button { x: 6; anchors.verticalCenter: parent.verticalCenter; visible: root.here !== null; size: 32; icon: Icons.back; onTapped: root.path = root.path.slice(0, -1) }
        Swap { x: 48; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; words: root.here ? root.here.text.replace(/_(?=\S)/, "") : root.app; strong: true; size: 15 }
    }

    Repeater {
        model: root.rows

        Item {
            id: row
            required property QsMenuEntry modelData
            width: root.width
            height: modelData.isSeparator ? 11 : 38
            Rectangle { visible: row.modelData.isSeparator; anchors.centerIn: parent; width: parent.width - 24; height: 1; color: Theme.raised }
            Rectangle {
                visible: !row.modelData.isSeparator
                anchors.fill: parent
                radius: Theme.r(13)
                opacity: row.modelData.enabled ? 1 : 0.4
                color: hover.hovered && row.modelData.enabled ? Theme.raised : "transparent"
                scale: press.pressed ? 0.97 : 1
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Behavior on scale { NumberAnimation { duration: 90 } }

                IconImage { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: row.modelData.icon !== ""; implicitSize: 17; source: row.modelData.icon }
                Label { x: row.modelData.icon ? 42 : 14; width: parent.width - x - 40; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.text.replace(/_(?=\S)/, "") }
                Icon { visible: row.modelData.hasChildren; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } path: Icons.more; size: 14; color: Theme.soft }
                Rectangle { visible: row.modelData.checkState !== Qt.Unchecked && !row.modelData.hasChildren; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } width: 8; height: 8; radius: 4; color: Theme.second }

                HoverHandler { id: hover; cursorShape: row.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
                TapHandler {
                    id: press
                    enabled: row.modelData.enabled
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: {
                        if (row.modelData.hasChildren) { root.path = [...root.path, row.modelData]; return; }
                        row.modelData.triggered();
                        Ui.close();
                    }
                }
            }
        }
    }
}
