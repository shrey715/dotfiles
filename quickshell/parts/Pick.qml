import QtQuick
import qs

// A small button with words. `on` fills it, and `bad` makes it red under the pointer.
Rectangle {
    id: root
    property string text
    property string icon: ""
    property bool on: false
    property bool bad: false
    signal tapped
    width: words.implicitWidth + (icon ? 48 : 26)
    height: 32
    radius: Theme.r(on ? 16 : 11)
    color: on ? Theme.accent : hover.hovered ? bad ? Theme.alert : Qt.lighter(Theme.raised, 1.35) : Theme.raised
    scale: press.pressed ? 0.95 : 1
    readonly property color face: on || bad && hover.hovered ? Theme.ground : Theme.ink
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Behavior on radius { NumberAnimation { duration: 180 } }
    Behavior on scale { NumberAnimation { duration: 90 } }
    Icon { visible: root.icon !== ""; x: 12; anchors.verticalCenter: parent.verticalCenter; path: root.icon; size: 15; color: root.face }
    Label { id: words; x: root.icon ? 34 : 13; anchors.verticalCenter: parent.verticalCenter; text: root.text; size: 13; strong: true; color: root.face }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.tapped() }
}
