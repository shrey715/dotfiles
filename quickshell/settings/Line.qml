import QtQuick
import qs
import qs.parts

// One setting: its name on the left, what sets it on the right.
Item {
    id: root
    property string name
    property string picture
    property string note             // a second line, such as why it has no effect for now
    property bool idle: false        // it can't be set for now
    default property alias control: side.data
    width: parent?.width ?? 0
    height: 46
    Image { id: image; x: 8; anchors.verticalCenter: parent.verticalCenter; visible: root.picture !== ""; width: visible ? 24 : 0; height: 24; source: root.picture; sourceSize: Qt.size(48, 48) }
    Column {
        x: root.picture ? 44 : 10
        width: root.width - x - side.width - 16
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; text: root.name; opacity: root.idle ? 0.5 : 1 }
        Label { width: parent.width; visible: text !== ""; text: root.note; size: 12; color: Theme.soft }
    }
    Row { id: side; anchors { right: parent.right; rightMargin: 6 } height: parent.height; spacing: 6; enabled: !root.idle; opacity: root.idle ? 0.4 : 1; Fade on opacity {} }
}
