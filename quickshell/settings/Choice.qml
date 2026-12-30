pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// A few values of one setting to choose from: [{ text, value }]. What marks the chosen one glides to the next.
Rectangle {
    id: root
    property string setting
    property var values: []
    readonly property int at: values.findIndex(v => Prefs.now[setting] === v.value)
    readonly property Item it: at >= 0 && all.count > at ? all.itemAt(at) : null
    anchors.verticalCenter: parent?.verticalCenter
    width: row.width + 6
    height: 34
    radius: Theme.knob(34)
    color: Theme.raised
    Rectangle {
        property bool set: false
        x: 3 + (root.it?.x ?? 0)
        y: 3
        width: root.it?.width ?? 0
        height: 28
        radius: Theme.knob(28)
        color: Theme.chosen
        opacity: root.it ? 1 : 0
        Glide on x { time: 0.24 }
        Glide on width { time: 0.24 }
        Fade on opacity {}
    }
    Row {
        id: row
        x: 3
        height: parent.height
        Repeater {
            id: all
            model: root.values
            Item {
                id: one
                required property var modelData
                required property int index
                width: words.implicitWidth + 24
                height: 34
                Label { id: words; anchors.centerIn: parent; text: one.modelData.text; size: 13; strong: root.at === one.index; value: false; color: root.at === one.index || over.hovered ? Theme.ink : Theme.soft; Behavior on color { ColorAnimation { duration: Theme.t(180) } } }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Prefs.set(root.setting, one.modelData.value) }
            }
        }
    }
}
