import QtQuick
import QtQuick.Templates as T
import qs

// A small button with words: Qt's Button, drawn our way. `on` is the one of several that is chosen, `highlighted` is what one
// came for, and `bad` turns red under the pointer.
T.Button {
    id: root
    property bool on: false
    property bool bad: false
    property int size: 13              // of the words
    property int room: 26              // beside them
    property color ground: highlighted ? bad ? Theme.alert : Theme.accent : on ? Theme.chosen : hovered ? bad ? Theme.alert : Qt.lighter(Theme.raised, 1.35) : Theme.raised
    property color face: highlighted && !bad ? Theme.upon : bad && (highlighted || hovered) ? Theme.over(Theme.alert) : Theme.ink
    Behavior on face { ColorAnimation { duration: Theme.t(200) } }

    implicitWidth: implicitContentWidth
    implicitHeight: 32
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    // As in Button.qml
    checked: on
    onToggled: checked = Qt.binding(() => on)
    onClicked: flood.arm(visualFocus ? Qt.point(width / 2, height / 2) : Qt.point(pressX, pressY))
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    opacity: enabled || !(parent?.enabled ?? true) ? 1 : 0.4
    scale: pressed ? 0.95 : 1
    Glide on scale { time: 0.14 }

    background: Rectangle {
        radius: Theme.knob(height)
        color: root.ground
        Glide on radius {}
        Behavior on color { enabled: !flood.busy; ColorAnimation { duration: Theme.fast } }
        Flood { id: flood; on: root.on }
        Mark { on: root.visualFocus; ground: parent.color }
    }
    contentItem: Item {
        implicitWidth: words.implicitWidth + root.room + (root.icon.name ? 22 : 0)
        Icon { visible: root.icon.name !== ""; x: 12; anchors.verticalCenter: parent.verticalCenter; path: root.icon.name; size: 15; color: root.face }
        Label { id: words; x: root.icon.name ? 34 : root.room / 2; anchors.verticalCenter: parent.verticalCenter; text: root.text; size: root.size; strong: true; color: root.face }
    }
    HoverHandler { cursorShape: Theme.hand(root) }
}
