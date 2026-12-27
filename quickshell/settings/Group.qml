import QtQuick
import qs
import qs.parts

// A titled block of settings.
Column {
    id: root
    property string title
    default property alias rows: inner.data
    property alias gap: inner.spacing
    width: parent?.width ?? 0
    spacing: 8
    Label { visible: root.title !== ""; x: 4; text: root.title; size: 13; color: Theme.soft }
    Rectangle {
        width: parent.width
        height: inner.height + 24
        radius: 22
        color: Theme.card
        Column { id: inner; x: 12; y: 12; width: parent.width - 24; spacing: 4 }
    }
}
