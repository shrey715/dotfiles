import QtQuick
import qs
import qs.parts
import qs.services

// An app in a list: its picture, what it is, and its button
Item {
    id: one
    property var it
    property int rank: 0                        // its place, when that says something
    readonly property var from: Store.here(it) ?? it.from[0]
    height: 68
    Rectangle { anchors { fill: parent; leftMargin: -8; rightMargin: -8; topMargin: 1; bottomMargin: 1 } radius: Theme.row(18); color: Theme.raised; opacity: over.hovered ? 0.55 : 0; Fade on opacity {} }
    Dots { id: place; visible: one.rank > 0; width: 22; anchors.verticalCenter: parent.verticalCenter; text: String(one.rank); pitch: 3; dot: 2.4; unlit: 0; dotted: true; color: one.rank < 4 ? Theme.ink : Theme.soft }
    Face { id: face; x: one.rank ? 32 : 0; anchors.verticalCenter: parent.verticalCenter; size: 48; icon: one.it.icon; name: one.it.name }
    Column {
        x: face.x + 62
        width: parent.width - x - get.width - 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label { width: parent.width; text: one.it.name; strong: true; value: false }
        Label { width: parent.width; text: one.it.text; size: 12; value: false; color: Theme.soft }
    }
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Store.show(one.it) }
    Get { id: get; anchors { right: parent.right; verticalCenter: parent.verticalCenter } name: one.it.name; from: one.from }
}
