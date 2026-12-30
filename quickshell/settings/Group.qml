import QtQuick
import qs
import qs.parts

// Settings that belong together, under a title. There is no box around them: the title and the room between two groups are enough.
// With outlines on (Colors) they get a frame.
Column {
    id: root
    property string title
    property string idle             // why none of it has an effect for now
    default property alias rows: inner.data
    property alias gap: inner.spacing
    readonly property int inset: Theme.hair > 0 ? 14 : 0
    width: parent?.width ?? 0
    spacing: 10
    // Groups come in one after the other.
    property real late: 1
    transform: Translate { y: root.late * 18 }
    opacity: 1 - late
    Component.onCompleted: { if (!Theme.pace) { late = 0; return; } come.wait = Math.min(6, Math.max(0, [...(parent?.children ?? [])].filter(c => c.visible).indexOf(root))) * Theme.t(38); come.start(); }
    SequentialAnimation { id: come; property int wait: 0; PauseAnimation { duration: come.wait } NumberAnimation { target: root; property: "late"; to: 0; duration: Theme.t(380); easing.type: Easing.OutQuint } }
    Item {
        visible: root.title !== ""
        width: parent.width
        height: words.height
        Label { id: words; text: root.title; size: 16; strong: true; value: false }
        Label { anchors { right: parent.right; rightMargin: 6; baseline: words.baseline } text: root.idle; size: 12; color: Theme.soft }
    }
    Rectangle {
        width: parent.width
        height: inner.height + root.inset * 2
        radius: Theme.r(22)
        color: "transparent"; border { width: Theme.hair; color: Theme.line }
        Column { id: inner; enabled: !root.idle; opacity: root.idle ? 0.4 : 1; Fade on opacity {} x: root.inset; y: root.inset; width: parent.width - root.inset * 2; spacing: 2 }
    }
}
