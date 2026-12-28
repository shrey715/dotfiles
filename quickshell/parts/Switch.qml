import QtQuick
import qs

Rectangle {
    id: root
    property bool on: false
    property bool busy: false
    signal toggled
    width: 44
    height: 26
    radius: Theme.r(13)
    color: on ? Theme.accent : Theme.raised
    Behavior on color { ColorAnimation { duration: 180 } }
    Rectangle {
        width: hold.pressed ? 24 : 18
        height: 18
        radius: Theme.r(9)
        y: 4
        x: root.on ? root.width - width - 4 : 4
        color: root.on ? Theme.ground : Theme.ink
        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 120 } }
        SequentialAnimation on opacity { running: root.busy; loops: Animation.Infinite; onStopped: parent.opacity = 1; NumberAnimation { to: 0.25; duration: 420 } NumberAnimation { to: 1; duration: 420 } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { id: hold; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.toggled() }
}
