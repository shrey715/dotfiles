pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services

// Three lines of a song: the one before, the one that is sung, and the next.
Item {
    id: root
    property color color: Theme.ink
    property color now: color          // the line that is sung
    property real line: 26
    property real size: 15
    height: line * 3
    clip: true
    Component.onCompleted: Lyrics.watchers++
    Component.onDestruction: Lyrics.watchers--
    Item {
        width: parent.width
        y: -(Lyrics.at - 1) * root.line
        Glide on y { time: 0.26 }
        Repeater {
            model: Lyrics.lines
            Loader {
                required property var modelData
                required property int index
                y: index * root.line
                width: parent.width
                active: Math.abs(index - Lyrics.at) < 5
                sourceComponent: Label {
                    height: root.line
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: parent.modelData.text || "·"
                    size: root.size
                    color: parent.index === Lyrics.at ? root.now : root.color
                    strong: parent.index === Lyrics.at
                    opacity: parent.index === Lyrics.at ? 1 : 0.4
                    Fade on opacity { come: 300 }
                }
            }
        }
    }
}
