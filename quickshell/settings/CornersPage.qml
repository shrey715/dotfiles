pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    property string picked: "topLeft"
    readonly property var acts: [{ text: "None", value: "" }, { text: "All workspaces", value: "overview" }, { text: "Current workspace", value: "windows" }, { text: "Launcher", value: "launcher" }, { text: "Empty workspace", value: "desktop" }, { text: "Notifications", value: "hub" }, { text: "Control panel", value: "control" }, { text: "Clipboard", value: "clips" }, { text: "Lock", value: "lock" }]
    Group {
        gap: 14
        Rectangle {
            width: parent.width
            height: 250
            radius: Theme.r(16)
            color: "#0a0a0a"
            Rectangle {
                id: screen
                anchors.centerIn: parent
                width: 340
                height: 191
                radius: Theme.r(16)
                color: Theme.raised
                Repeater {
                    model: ["topLeft", "topRight", "bottomLeft", "bottomRight"]
                    Item {
                        id: corner
                        required property string modelData
                        readonly property string act: Prefs.now.corners[modelData] ?? ""
                        x: modelData.endsWith("Left") ? 0 : screen.width / 2
                        y: modelData.startsWith("top") ? 0 : screen.height / 2
                        width: screen.width / 2
                        height: screen.height / 2
                        Rectangle { x: corner.modelData.endsWith("Left") ? -7 : parent.width - 15; y: corner.modelData.startsWith("top") ? -7 : parent.height - 15; width: 22; height: 22; radius: 11; color: corner.act ? Theme.second : Theme.soft; border { width: root.picked === corner.modelData ? 3 : 0; color: Theme.ink } }
                        Label { anchors.centerIn: parent; text: root.acts.find(a => a.value === corner.act)?.text ?? ""; visible: corner.act !== ""; size: 12; strong: true }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.picked = corner.modelData }
                    }
                }
            }
        }
        Flow {
            width: parent.width
            spacing: 6
            Repeater { model: root.acts; Pick { required property var modelData; text: modelData.text; on: (Prefs.now.corners[root.picked] ?? "") === modelData.value; onTapped: Prefs.set("corners", Object.assign({}, Prefs.now.corners, { [root.picked]: modelData.value })) } }
        }
    }
}
