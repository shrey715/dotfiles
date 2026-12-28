import QtQuick
import qs
import qs.parts

Rectangle {
    id: root
    property alias icon: icon.path
    property string name
    property string note
    property bool on: false
    property bool available: true
    property bool opens: false
    signal tapped
    signal opened
    readonly property color face: on ? Theme.ground : Theme.ink

    width: (Theme.panel - Theme.gap) / 2
    height: 60
    radius: Theme.r(on ? 30 : 18)
    color: on ? Theme.accent : hover.hovered ? Theme.raised : Theme.card
    opacity: available ? 1 : 0.45
    scale: press.pressed ? 0.97 : 1
    Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Behavior on scale { NumberAnimation { duration: 90 } }

    Icon { id: icon; x: 16; anchors.verticalCenter: parent.verticalCenter; size: 20; color: root.face }
    Column {
        x: 46
        width: parent.width - x - (root.opens ? 40 : 14)
        y: (parent.height - height) / 2
        Behavior on y { enabled: note.ready; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Label { width: parent.width; text: root.name; size: 14; strong: true; color: root.face }
        Swap { id: note; width: parent.width; visible: words !== ""; words: root.note; size: 12; color: Qt.alpha(root.face, 0.78) }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; enabled: root.available; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.tapped() }

    Item {
        visible: root.opens && root.available
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        width: 36
        height: parent.height
        Rectangle { anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: Qt.alpha(root.face, over.hovered ? 0.18 : 0) }
        Icon { anchors.centerIn: parent; path: Icons.more; size: 15; color: root.face }
        HoverHandler { id: over }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.opened() }
    }
}
