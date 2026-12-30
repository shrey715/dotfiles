import QtQuick
import qs
import qs.parts

// A titled block of settings.
Column {
    id: root
    property string title
    property string idle             // why none of it has an effect for now
    default property alias rows: inner.data
    property alias gap: inner.spacing
    width: parent?.width ?? 0
    spacing: 8
    Item {
        visible: root.title !== ""
        width: parent.width
        height: words.height
        Title { id: words; x: 4; text: root.title; color: Theme.soft }
        Label { anchors { right: parent.right; rightMargin: 6; baseline: words.baseline } text: root.idle; size: 12; color: Theme.soft }
    }
    Rectangle {
        width: parent.width
        height: inner.height + 24
        radius: Theme.r(22)
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Column { id: inner; enabled: !root.idle; opacity: root.idle ? 0.4 : 1; Fade on opacity {} x: 12; y: 12; width: parent.width - 24; spacing: 4 }
    }
}
