import QtQuick
import qs

// Pressed on or off, a button takes its new color from the spot where it was pressed, dot by dot. It lies in the button before
// everything else, which calls `arm` when it is pressed and leaves its own fade out while this is `busy`.
ShaderEffect {
    id: root
    property bool on: false
    readonly property bool busy: armed || run.running
    property bool armed: false
    property color was
    property real fromX
    property real fromY
    property real reach
    readonly property real wide: width
    readonly property real high: height
    readonly property real corner: Math.min(parent.radius, Math.min(width, height) / 2)
    readonly property real cell: 5
    function arm(at: point): void {
        if (!Theme.moves("fill") || run.running) return;
        was = parent.color;
        fromX = at.x;
        fromY = at.y;
        armed = true;
        wait.restart();
    }
    // What is switched may need a moment to answer, or do nothing.
    Timer { id: wait; interval: 1200; onTriggered: root.armed = false }
    onOnChanged: if (armed) { reach = 0; run.start(); armed = false; wait.stop(); }
    NumberAnimation { id: run; target: root; property: "reach"; from: 0; to: Math.hypot(Math.max(root.fromX, root.width - root.fromX), Math.max(root.fromY, root.height - root.fromY)) + root.cell * 6; duration: Theme.t(420); easing.type: Easing.OutQuad }
    anchors.fill: parent
    visible: run.running
    fragmentShader: Qt.resolvedUrl("flood.frag.qsb")
}
