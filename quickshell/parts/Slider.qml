import QtQuick
import qs

// Drag or click it, and in a panel scroll on it. The icon can be tapped.
Rectangle {
    id: root
    property real value: 0
    property alias icon: icon.path
    property bool dim: false
    property bool bare: false                       // only the dots and the number, for rows of settings
    property string said: Math.round(value * 100)   // what stands at the end
    property color ground: Theme.raised
    signal moved(value: real)
    // Not in a window with a page to scroll: it would change under your fingers.
    property bool wheelEnabled: !Theme.windowed(root)
    // While you drag it is there at once. Set by something else, the dots run to it.
    property real shown: value
    Behavior on shown { enabled: !hand.pressed; NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutCubic } }
    signal iconTapped

    readonly property int start: icon ? 42 : bare ? 0 : 14
    readonly property int room: width - start - (bare ? 58 : Math.max(52, end.implicitWidth + 28))

    implicitHeight: 40
    radius: Theme.knob(height)
    color: bare ? "transparent" : ground

    Icon { id: icon; x: 13; anchors.verticalCenter: parent.verticalCenter; color: root.dim ? Theme.soft : Theme.ink }
    DotBar {
        x: root.start
        anchors.verticalCenter: parent.verticalCenter
        columns: Math.floor(root.room / pitch)
        rows: root.bare ? 2 : 3
        pitch: 7
        dot: 4
        value: root.shown
        color: root.dim ? Theme.soft : Theme.ink
        last: root.dim ? Theme.soft : Theme.second
    }
    Label { id: end; anchors { right: parent.right; rightMargin: root.bare ? 0 : 14; verticalCenter: parent.verticalCenter } text: root.said; size: 13; strong: !root.bare; color: root.bare ? Theme.soft : Theme.ink }

    Steps { enabled: root.wheelEnabled; onStepped: by => root.moved(Math.max(0, Math.min(1, root.value + by * 0.04))) }
    MouseArea {
        id: hand
        anchors.fill: parent
        property bool onIcon: false
        cursorShape: Qt.PointingHandCursor
        function at(x: real): real { return Math.max(0, Math.min(1, (x - root.start) / root.room)); }
        onPressed: mouse => { onIcon = mouse.x < root.start; if (!onIcon) root.moved(at(mouse.x)); }
        onPositionChanged: mouse => { if (!onIcon) root.moved(at(mouse.x)); }
        onReleased: mouse => { if (onIcon && mouse.x < root.start) root.iconTapped(); }
    }
}
