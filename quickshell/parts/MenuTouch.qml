import QtQuick
import qs

// Over a row of a menu. It is chosen by a click, or by letting go there of the button that opened the menu.
Item {
    id: root
    readonly property bool over: hover.hovered || slid
    readonly property bool held: press.pressed || slid
    property bool slid: false
    signal chosen
    anchors.fill: parent
    function here(): bool { return enabled && Ui.holder === Window.window && contains(mapFromItem(null, Ui.finger.x, Ui.finger.y)); }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.chosen() }
    Connections {
        target: Ui
        function onFingerDown(): void { if (root.here()) Ui.inMenu = true; }
        function onFingerMoved(): void { root.slid = root.here(); }
        function onFingerUp(): void { if (!root.slid) return; root.slid = false; root.chosen(); }
    }
}
