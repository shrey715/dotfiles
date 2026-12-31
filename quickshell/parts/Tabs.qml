pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs

// Names in a row, with a thumb that stretches to the one you pick: Qt's TabBar, drawn our way. `marks` puts a dot on some.
T.TabBar {
    id: root
    property var names: []
    property var marks: []
    property int current: 0
    property color ground: Theme.card
    signal picked(index: int)
    readonly property real wide: (width - 8) / Math.max(1, names.length)
    function pick(index: int): void { if (index < 0 || index >= names.length) return; thumb.ahead = index > current; picked(index); }
    // The arrow keys go along it, and Tab leaves it.
    function step(by: int): void { pick(current + by); itemAt(current)?.forceActiveFocus(Qt.TabFocusReason); }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)

    implicitWidth: 300
    implicitHeight: 40
    padding: 4
    spacing: 0
    contentHeight: 32
    currentIndex: current
    background: Rectangle {
        radius: Theme.knob(40)
        color: root.ground
        border { width: Theme.hair; color: Theme.line }
        Rectangle {
            id: thumb
            property real a: root.current * root.wide
            property real b: a + root.wide
            property bool ahead: true
            x: 4 + a
            y: 4
            width: b - a
            height: 32
            radius: Theme.knob(32)
            color: Theme.chosen
            Glide on a { time: thumb.ahead ? 0.28 : 0.18 }
            Glide on b { time: thumb.ahead ? 0.18 : 0.28 }
        }
    }
    contentItem: ListView { model: root.contentModel; currentIndex: root.currentIndex; orientation: ListView.Horizontal; interactive: false }
    Repeater {
        model: root.names
        T.TabButton {
            id: tab
            required property string modelData
            required property int index
            text: modelData
            width: root.wide
            implicitHeight: 32
            hoverEnabled: true
            focusPolicy: index === root.current || activeFocus ? Qt.TabFocus : Qt.NoFocus
            onClicked: { root.pick(index); root.currentIndex = Qt.binding(() => root.current); }
            background: Rectangle { color: "transparent"; radius: Theme.knob(32); Mark { on: tab.visualFocus } }
            contentItem: Item {
                Label { id: name; anchors.centerIn: parent; text: tab.text; size: 13; strong: true; color: tab.index === root.current || tab.hovered ? Theme.ink : Theme.soft; Behavior on color { ColorAnimation { duration: Theme.fast } } }
                Rectangle { visible: root.marks[tab.index] ?? false; anchors { left: name.right; leftMargin: 5; verticalCenter: parent.verticalCenter } width: 6; height: 6; radius: 3; color: Theme.second }
            }
            HoverHandler { cursorShape: Theme.hand(tab) }
        }
    }
}
