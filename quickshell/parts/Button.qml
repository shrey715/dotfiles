import QtQuick
import qs
import qs.services

// A round button with an icon.
Rectangle {
    id: root
    property var scheme: Theme         // or a desktop tile, which has colors of its own
    property alias icon: icon.path
    property alias filled: icon.filled
    property int size: 36
    property bool on: false
    property bool enabledHere: true
    property color tone: root.scheme.ink
    signal tapped

    implicitWidth: size
    implicitHeight: size
    radius: on && Prefs.now.round > 0.5 ? size / 2 : Math.min(size / 2, size * 0.36 * Prefs.now.round)
    color: on ? root.scheme.accent : hover.hovered ? Qt.lighter(root.scheme.raised, 1.25) : root.scheme.raised
    opacity: enabledHere ? 1 : 0.35
    scale: press.pressed ? 0.92 : 1

    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Behavior on scale { NumberAnimation { duration: 90 } }

    Icon { id: icon; anchors.centerIn: parent; size: root.size * 0.5; color: root.on ? root.scheme.ground : root.tone }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; enabled: root.enabledHere; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.tapped() }
}
