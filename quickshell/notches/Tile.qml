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
    property color face: on ? Theme.upon : Theme.ink
    Behavior on face { ColorAnimation { duration: Theme.t(200) } }

    width: (Theme.panel - Theme.gap) / 2
    height: 60
    radius: on ? Theme.knob(60) : Theme.r(18)
    color: on ? Theme.accent : hover.hovered ? Theme.raised : Theme.card
    opacity: available ? 1 : 0.45
    scale: press.pressed ? 0.97 : 1
    Glide on radius {}
    Behavior on color { enabled: !flood.busy; ColorAnimation { duration: Theme.fast } }
    Glide on scale { time: 0.14 }

    onOnChanged: swell.restart()
    Swell { id: swell; of: icon }
    Flood { id: flood; on: root.on }
    Icon { id: icon; x: 16; anchors.verticalCenter: parent.verticalCenter; size: 20; color: root.face }
    Column {
        x: 46
        width: parent.width - x - (root.opens ? 40 : 14)
        y: (parent.height - height) / 2
        Glide on y { enabled: note.ready }
        Label { width: parent.width; text: root.name; size: 14; strong: true; color: root.face }
        Swap { id: note; width: parent.width; visible: words !== ""; words: root.note; size: 12; color: Qt.alpha(root.face, 0.78) }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; enabled: root.available; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: point => { flood.arm(point.position); root.tapped(); } }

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
