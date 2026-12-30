import QtQuick
import qs
import qs.parts

// An app's own picture, or its first letter
Item {
    id: root
    property string icon
    property string name
    property int size: 44
    width: size
    height: size
    Image { id: shot; anchors.fill: parent; source: root.icon.startsWith("/") ? "file://" + root.icon : root.icon; sourceSize: Qt.size(root.size * 2, root.size * 2); asynchronous: true; cache: false; opacity: status === Image.Ready ? 1 : 0; Fade on opacity { come: 180 } }
    Rectangle { anchors.fill: parent; visible: !root.icon; radius: Theme.pic(root.size * 0.7); color: Theme.raised; Label { anchors.centerIn: parent; text: root.name.charAt(0).toUpperCase(); size: root.size * 0.45; strong: true; value: false } }
}
