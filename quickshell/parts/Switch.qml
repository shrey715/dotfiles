import QtQuick
import QtQuick.Templates as T
import qs

// Qt's Switch, drawn our way. `on` is what is so, and `toggled` asks for the other: it moves once that has changed.
T.Switch {
    id: root
    property bool on: false
    property bool busy: false
    implicitWidth: 44
    implicitHeight: 26
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    checked: on
    onToggled: checked = Qt.binding(() => on)
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()

    indicator: Rectangle {
        width: 44
        height: 26
        y: (root.height - height) / 2
        radius: Theme.knob(26)
        color: root.on ? Theme.accent : Theme.raised
        Behavior on color { ColorAnimation { duration: Theme.t(180) } }
        Mark { on: root.visualFocus; ground: parent.color }
        Rectangle {
            width: root.pressed ? 24 : 18
            height: 18
            radius: Theme.knob(18)
            y: 4
            x: 4 + (root.pressed ? root.visualPosition : root.on ? 1 : 0) * (parent.width - width - 8)
            color: root.on ? Theme.upon : Theme.ink
            Glide on x { enabled: !root.pressed }
            Glide on width { time: 0.14 }
            SequentialAnimation on opacity { running: root.busy; loops: Animation.Infinite; onStopped: parent.opacity = 1; NumberAnimation { to: 0.25; duration: 420 } NumberAnimation { to: 1; duration: 420 } }
        }
    }
    HoverHandler { cursorShape: Theme.hand(root) }
}
