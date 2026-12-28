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
    Title { visible: root.title !== ""; x: 4; text: root.title; color: Theme.soft }
    Rectangle {
        width: parent.width
        height: inner.height + 24
        radius: Theme.r(22)
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Column { id: inner; x: 12; y: 12; width: parent.width - 24; spacing: 4 }
    }
}
