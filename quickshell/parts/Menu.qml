pragma ComponentBehavior: Bound

import QtQuick
import qs

// Rows of { icon, text, key, on, bad, run }. `false` in the list is left out, "line" draws one.
Column {
    id: root
    property var rows: []
    signal ran
    width: 272
    spacing: 2

    Repeater {
        model: root.rows.filter(Boolean)

        Item {
            id: row
            required property var modelData
            readonly property bool line: modelData === "line"
            readonly property bool bad: modelData.bad ?? false
            width: root.width
            height: line ? 13 : 38

            Rectangle { visible: row.line; anchors.centerIn: parent; width: parent.width - 24; height: 1; color: Theme.raised }
            Rectangle {
                visible: !row.line
                anchors.fill: parent
                radius: Theme.row(13)
                color: touch.over ? row.bad ? Theme.alert : Theme.raised : "transparent"
                scale: touch.held ? 0.97 : 1
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Glide on scale { time: 0.14 }
                readonly property color face: touch.over && row.bad ? Theme.ground : Theme.ink
                id: face

                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; path: row.modelData.icon ?? ""; size: 17; color: face.face }
                Label { x: 42; width: parent.width - 42 - (row.modelData.key ? 74 : row.modelData.on ? 32 : 10); anchors.verticalCenter: parent.verticalCenter; text: row.modelData.text ?? ""; color: face.face }
                Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } visible: !dot.visible; text: row.modelData.key ?? ""; size: 11; color: touch.over && row.bad ? Theme.ground : Theme.soft }
                Rectangle { id: dot; visible: row.modelData.on ?? false; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } width: 8; height: 8; radius: 4; color: Theme.second }
                MenuTouch { id: touch; enabled: !row.line; onChosen: { Ui.close(); const run = row.modelData.run; root.ran(); run(); } }
            }
        }
    }
}
