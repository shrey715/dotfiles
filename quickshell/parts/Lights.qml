pragma ComponentBehavior: Bound

import QtQuick
import qs

// Dots around a notch that tell something without words: `way` is "ring", "alert", "fill" or "left". The last two show
// `value`, from the middle of the bottom outward.
Item {
    id: root
    property string way: ""
    property real value: 0
    property real corner: 16
    property real gap: 7
    property real dot: 3
    readonly property int count: 45
    property string last: ""         // while it fades out
    property int step: 0
    onWayChanged: { if (way) last = way; step = 0; }
    opacity: way ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 260 } }
    Timer { interval: root.last === "ring" ? 110 : 60; repeat: true; running: root.visible && ["ring", "alert"].includes(root.last); onTriggered: root.step++ }
    property real shown: 0
    onValueChanged: shown = value
    Component.onCompleted: shown = value
    Behavior on shown { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }

    // The way along the notch: down the left side, along the bottom and up the right side
    readonly property real r: Math.min(corner, height / 2) + gap
    readonly property real side: Math.max(0, height + gap - r - 14)
    readonly property real flat: Math.max(0, width + 2 * gap - 2 * r)
    readonly property real arc: r * Math.PI / 2
    readonly property real all: 2 * side + 2 * arc + flat
    function spot(s: real): var {
        const l = -gap, b = height + gap;
        if (s < side) return [l, 14 + s];
        s -= side;
        if (s < arc) { const a = s / r; return [l + r - r * Math.cos(a), b - r + r * Math.sin(a)]; }
        s -= arc;
        if (s < flat) return [l + r + s, b];
        s -= flat;
        if (s < arc) { const a = s / r; return [width + gap - r + r * Math.sin(a), b - r + r * Math.cos(a)]; }
        return [width + gap, b - r - (s - arc)];
    }
    Repeater {
        model: root.count
        Rectangle {
            required property int index
            readonly property var at: root.spot(root.all * index / (root.count - 1))
            readonly property int out: Math.abs(index - (root.count - 1) / 2)       // from the middle
            readonly property int lit: Math.round(root.shown * (root.count - 1) / 2)
            readonly property bool on: root.last === "ring" ? (index + root.step) % 6 < 3 : root.last === "alert" ? root.step % 10 < 6 && out <= root.step % 10 * 6 : out <= lit && root.shown > 0
            x: at[0] - root.dot / 2
            y: at[1] - root.dot / 2
            width: root.dot
            height: root.dot
            radius: root.dot / 2
            color: root.last === "ring" || root.last === "alert" ? Theme.second : out === lit ? Theme.second : Theme.ink
            opacity: on ? 1 : 0.14
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
    }
}
