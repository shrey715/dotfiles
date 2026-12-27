import QtQuick
import qs
import qs.parts

// One setting: its name on the left, what sets it on the right.
Item {
    id: root
    property string name
    property string picture
    default property alias control: side.data
    width: parent?.width ?? 0
    height: 46
    Image { id: image; x: 8; anchors.verticalCenter: parent.verticalCenter; visible: root.picture !== ""; width: visible ? 24 : 0; height: 24; source: root.picture; sourceSize: Qt.size(48, 48) }
    Label { x: root.picture ? 44 : 10; width: root.width - x - side.width - 16; anchors.verticalCenter: parent.verticalCenter; text: root.name }
    Row { id: side; anchors { right: parent.right; rightMargin: 6 } height: parent.height; spacing: 6 }
}
