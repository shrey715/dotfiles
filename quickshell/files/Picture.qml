import QtQuick
import qs
import qs.parts
import qs.services

// What a file looks like: the small picture of it, or an icon for its kind
Item {
    id: root
    property var f                              // { path, name, dir, size }
    property bool large: false
    readonly property string end: f ? Files.end(f) : ""
    readonly property string file: f ? (Files.thumbs, Files.thumb(f, end, large)) : ""
    Icon { anchors.centerIn: parent; visible: shot.status !== Image.Ready; size: root.large ? root.height * 0.62 : Math.max(18, root.height * 0.5); line: root.large ? 1 : 1.7; color: root.f?.dir ? Theme.ink : Theme.soft; path: root.f ? Files.icon(root.f, root.end) : "" }
    Image { id: shot; anchors.fill: parent; source: root.file; sourceSize: Qt.size(root.large ? 256 : 88, root.large ? 256 : 88); fillMode: root.large ? Image.PreserveAspectFit : Image.PreserveAspectCrop; asynchronous: true; cache: false }
}
