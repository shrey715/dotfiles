import QtQuick
import qs

// A ring of dots that fills clockwise. Whatever is put in it sits in the middle.
Item {
    id: root
    property var scheme: Theme         // or a desktop tile, which has colors of its own
    property real value: 0
    property int count: 40
    property real dot: 5
    property color color: root.scheme.ink
    property color last: root.scheme.second
    default property alias content: middle.data
    readonly property int lit: value > 0 ? Math.max(1, Math.round(value * count)) : 0
    Repeater {
        model: root.count
        Rectangle {
            required property int index
            readonly property real turn: index / root.count * 2 * Math.PI
            x: root.width / 2 + Math.sin(turn) * (root.width - root.dot) / 2 - root.dot / 2
            y: root.height / 2 - Math.cos(turn) * (root.height - root.dot) / 2 - root.dot / 2
            width: root.dot; height: root.dot; radius: root.dot / 2
            color: index === root.lit - 1 ? root.last : index < root.lit ? root.color : Qt.alpha(root.scheme.ink, 0.16)
        }
    }
    Item { id: middle; anchors.fill: parent }
}
