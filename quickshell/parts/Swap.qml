import QtQuick
import qs

// A label whose words change by fading, not by jumping.
Label {
    id: root
    property string words
    property bool ready: false

    onWordsChanged: if (!ready || !visible) text = words; else swap.restart()
    Component.onCompleted: { text = words; ready = true; }

    SequentialAnimation {
        id: swap
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: Theme.t(110); easing.type: Easing.InQuad }
        ScriptAction { script: root.text = root.words }
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: Theme.t(200); easing.type: Easing.OutQuad }
    }
}
