import QtQuick
import QtQuick.Effects
import qs

// Words in a window that isn't wider than `most`. Longer ones rest, slide through once with soft edges, and rest again.
Item {
    id: root
    property string words
    property int most: 150
    property int size: 13
    property color color: Theme.ink
    property bool moving: true
    property int rest: 5000            // between two rounds, in ms
    property real speed: 24            // pixels a second
    property bool led: false           // something beside it that redraws all the time calls step(), which costs less than a clock of its own
    readonly property bool long: first.implicitWidth > width + 1
    readonly property int gap: 40
    readonly property real way: first.implicitWidth + gap
    implicitWidth: Math.min(most, Math.ceil(first.implicitWidth))
    implicitHeight: first.implicitHeight

    property string shown
    Component.onCompleted: shown = words
    onWordsChanged: if (visible && shown) swap.restart(); else shown = words
    SequentialAnimation {
        id: swap
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: Theme.t(110); easing.type: Easing.InQuad }
        ScriptAction { script: { root.shown = root.words; root.again(); } }
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: Theme.t(200); easing.type: Easing.OutQuad }
    }

    Item {
        id: view
        anchors.fill: parent
        clip: true
        layer.enabled: root.long
        visible: !root.long
        Row {
            id: strip
            height: parent.height
            spacing: root.gap
            Label { id: first; elide: Text.ElideNone; value: false; text: root.shown; size: root.size; color: root.color }
            Label { visible: root.long; elide: Text.ElideNone; value: false; text: root.shown; size: root.size; color: root.color }
        }
    }
    // The left edge is only soft while something slides out there, and not where a round begins and ends.
    Rectangle {
        id: edges
        anchors.fill: parent
        visible: false
        layer.enabled: true
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, Math.max(0, 1 - Math.min(-strip.x, root.way + strip.x) / 12)) }
            GradientStop { position: 0.12; color: "white" }
            GradientStop { position: 0.84; color: "white" }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    MultiEffect { visible: root.long; anchors.fill: parent; source: view; maskEnabled: true; maskSource: edges; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }

    // One whole pixel at a time. An animation would draw twice as often for the same distance.
    readonly property bool able: long && visible && moving && Theme.pace > 0
    onLongChanged: again()
    property bool going: false
    function again(): void { strip.x = 0; going = false; pause.restart(); }
    function step(): void { if (!going || !able) return; if (strip.x - 1 <= -way) again(); else strip.x -= 1; }
    Timer { id: pause; interval: root.rest; onTriggered: root.going = true }
    Timer { interval: 1000 / root.speed; repeat: true; running: root.going && root.able && !root.led; onTriggered: root.step() }
}
