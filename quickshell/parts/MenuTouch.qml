import QtQuick
import qs

// Lets a row of a menu be chosen by letting go there of the button that opened the menu. A click on it is Qt's.
Item {
    id: root
    property bool slid: false
    signal chosen
    anchors.fill: parent
    function here(): bool { return enabled && Ui.holder === Window.window && contains(mapFromItem(null, Ui.finger.x, Ui.finger.y)); }
    Connections {
        target: Ui
        function onFingerDown(): void { if (root.here()) Ui.inMenu = true; }
        function onFingerMoved(): void { root.slid = root.here(); }
        function onFingerUp(): void { if (!root.slid) return; root.slid = false; root.chosen(); }
    }
}
