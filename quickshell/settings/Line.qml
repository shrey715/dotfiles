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
    // With only a switch in it, all of the row switches it.
    readonly property Item flip: { const all = [...side.children].filter(c => c.visible); return all.length === 1 && all[0] instanceof Switch ? all[0] : null; }
    Rectangle { anchors { fill: parent; margins: 1 } radius: Theme.r(14); color: Theme.raised; opacity: over.hovered && root.flip && !root.idle ? 0.45 : 0; visible: opacity > 0; Fade on opacity {} }
    HoverHandler { id: over; enabled: root.flip !== null; cursorShape: Qt.PointingHandCursor }
    TapHandler { enabled: root.flip !== null && !root.idle; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.flip.toggled() }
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
