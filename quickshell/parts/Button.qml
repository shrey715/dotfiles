import QtQuick
import QtQuick.Templates as T
import qs

// A round button with an icon: Qt's Button, drawn our way. `on` is the state it shows, which only you change.
// Tab gets to it and a click doesn't take the keyboard away from anything.
T.Button {
    id: root
    property var scheme: Theme         // or a desktop tile, which has colors of its own
    property bool filled: false
    property int size: 36
    property bool on: false
    property color tone: root.scheme.ink

    implicitWidth: size
    implicitHeight: size
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    text: Icons.words(icon.name)       // it isn't drawn: a screen reader says it
    // Qt turns it over with a click. It goes back at once to what is so, and follows when that changes.
    checked: on
    onToggled: checked = Qt.binding(() => on)
    onClicked: flood.arm(visualFocus ? Qt.point(width / 2, height / 2) : Qt.point(pressX, pressY))
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    opacity: enabled || !(parent?.enabled ?? true) ? 1 : 0.35
    scale: pressed ? 0.92 : 1
    Glide on scale { time: 0.14 }

    background: Rectangle {
        radius: Theme.knob(root.size)
        color: root.on ? root.flat ? Theme.chosen : root.scheme.accent : root.hovered ? Qt.lighter(root.scheme.raised, 1.25) : root.flat ? "transparent" : root.scheme.raised
        Glide on radius {}
        Behavior on color { enabled: !flood.busy; ColorAnimation { duration: Theme.fast } }
        Flood { id: flood; on: root.on }
        Mark { on: root.visualFocus; ground: parent.color }
    }
    contentItem: Item {
        Icon { id: sign; anchors.centerIn: parent; path: root.icon.name; filled: root.filled; size: root.size * 0.5; color: root.on && !root.flat ? root.scheme.upon ?? root.scheme.ground : root.tone; Behavior on color { ColorAnimation { duration: Theme.t(200) } } }
    }
    onOnChanged: swell.restart()
    Swell { id: swell; of: sign }
    HoverHandler { cursorShape: Theme.hand(root) }
}
