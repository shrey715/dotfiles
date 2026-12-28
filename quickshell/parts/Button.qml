import QtQuick
import qs
import qs.services

// A round button with an icon.
Rectangle {
    id: root
    property alias icon: icon.path
    property alias filled: icon.filled
    property int size: 36
    property bool on: false
    property bool enabledHere: true
    property color tone: Theme.ink
    signal tapped

    implicitWidth: size
    implicitHeight: size
    radius: on && Prefs.now.round > 0.5 ? size / 2 : Math.min(size / 2, size * 0.36 * Prefs.now.round)
    color: on ? Theme.accent : hover.hovered ? Qt.lighter(Theme.raised, 1.25) : Theme.raised
    opacity: enabledHere ? 1 : 0.35
    scale: press.pressed ? 0.92 : 1

    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Behavior on scale { NumberAnimation { duration: 90 } }

    Icon { id: icon; anchors.centerIn: parent; size: root.size * 0.5; color: root.on ? Theme.ground : root.tone }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; enabled: root.enabledHere; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.tapped() }
}
