import QtQuick
import qs
import qs.parts

// A font, in its own letters.
Item {
    id: root
    property var sheet
    readonly property size wanted: Qt.size(680, 340)
    readonly property string said: own.status === FontLoader.Ready ? own.font.family : ""
    FontLoader { id: own; source: root.sheet?.url ?? "" }
    Column {
        x: 24
        y: 12
        width: parent.width - 48
        spacing: 14
        Repeater {
            model: [[56, "Aa Bb Cc 123"], [26, "ABCDEFGHIJKLMNOPQRSTUVWXYZ"], [26, "abcdefghijklmnopqrstuvwxyz"], [22, "0123456789 &@#%?!()[]{}"], [16, "The quick brown fox jumps over the lazy dog"]]
            Text { required property var modelData; width: parent.width; elide: Text.ElideRight; text: modelData[1]; textFormat: Text.PlainText; color: Theme.ink; font { family: root.said || Theme.font; pixelSize: modelData[0] } }
        }
    }
}
