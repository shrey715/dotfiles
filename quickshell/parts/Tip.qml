import QtQuick
import qs

// Says what an icon in the bar is, once the pointer rests on it: `Tip { text: "Sound" }`. notches/Top.qml draws it.
HoverHandler {
    id: root
    property string text
    // The first one takes a moment. The next one beside it comes at once.
    property Timer wait: Timer { interval: Ui.tip ? 40 : 450; onTriggered: if (root.hovered && root.text) Ui.tip = root }
    onHoveredChanged: if (hovered) wait.restart(); else { wait.stop(); if (Ui.tip === root) Ui.tip = null; }
    Component.onDestruction: if (Ui.tip === root) Ui.tip = null
}
