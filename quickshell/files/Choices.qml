import QtQuick
import qs
import qs.parts

// The menu under the pointer. A click beside it or Escape closes it.
Item {
    id: root
    property bool on: false
    signal gone
    anchors.fill: parent
    z: 40
    function show(list: var, x: real, y: real): void {
        menu.rows = list.filter(Boolean);
        on = true;
        card.low = y > height - menu.height - 24;
        card.x = Math.max(8, Math.min(x, width - card.width - 8));
        card.y = Math.max(8, Math.min(y, height - menu.height - 24));
    }
    MouseArea { anchors.fill: parent; visible: root.on; acceptedButtons: Qt.AllButtons; onPressed: root.on = false }
    Rectangle {
        id: card
        width: 288
        height: menu.height + 16
        radius: Theme.row(14) + 8
        color: Theme.card
        border { width: Theme.hair || 1; color: Theme.hair ? Theme.line : Theme.raised }
        opacity: root.on ? 1 : 0
        visible: opacity > 0
        enabled: root.on
        Fade on opacity { go: 90 }
        // It unfolds from where the pointer is.
        property bool low: false
        transformOrigin: low ? Item.BottomLeft : Item.TopLeft
        scale: root.on ? 1 : 0.94
        Behavior on scale { NumberAnimation { duration: Theme.t(root.on ? 240 : 90); easing.type: Easing.OutQuint } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Menu { id: menu; x: 8; y: 8; width: parent.width - 16; onRan: { root.on = false; root.gone(); } }
    }
    Shortcut { sequence: "Escape"; enabled: root.on; onActivated: root.on = false }
}
