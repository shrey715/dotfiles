import QtQuick
import QtQuick.Templates as T
import qs
import qs.parts

// A switch of the control panel: Qt's Button, drawn our way. With `opens` the arrow in it goes to its page.
T.Button {
    id: root
    property string name
    property string note
    property bool on: false
    property bool opens: false
    signal opened
    property color face: on ? Theme.upon : Theme.ink
    Behavior on face { ColorAnimation { duration: Theme.t(200) } }

    implicitWidth: (Theme.panel - Theme.gap) / 2
    implicitHeight: 60
    text: name + (note ? ", " + note : "")
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    checked: on
    onToggled: checked = Qt.binding(() => on)
    onClicked: flood.arm(visualFocus ? Qt.point(width / 2, height / 2) : Qt.point(pressX, pressY))
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    opacity: enabled || !(parent?.enabled ?? true) ? 1 : 0.45
    scale: pressed ? 0.97 : 1
    Glide on scale { time: 0.14 }

    background: Rectangle {
        radius: root.on ? Theme.knob(60) : Theme.r(18)
        color: root.on ? Theme.accent : root.hovered ? Theme.raised : Theme.card
        Glide on radius {}
        Behavior on color { enabled: !flood.busy; ColorAnimation { duration: Theme.fast } }
        Flood { id: flood; on: root.on }
        Mark { on: root.visualFocus; ground: parent.color }
    }
    onOnChanged: swell.restart()
    Swell { id: swell; of: sign }
    contentItem: Item {
        Icon { id: sign; path: root.icon.name; x: 16; anchors.verticalCenter: parent.verticalCenter; size: 20; color: root.face }
        Column {
            x: 46
            width: parent.width - x - (root.opens ? 40 : 14)
            y: (parent.height - height) / 2
            Glide on y { enabled: note.ready }
            Label { width: parent.width; text: root.name; size: 14; strong: true; color: root.face }
            Swap { id: note; width: parent.width; visible: words !== ""; words: root.note; size: 12; color: Qt.alpha(root.face, 0.78) }
        }
    }
    HoverHandler { cursorShape: Theme.hand(root) }
    Item {
        visible: root.opens && root.enabled
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        width: 36
        height: parent.height
        Rectangle { anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: Qt.alpha(root.face, over.hovered ? 0.18 : 0) }
        Icon { anchors.centerIn: parent; path: Icons.more; size: 15; color: root.face }
        Press { id: over; round: 14; text: root.name + ", details"; onClicked: root.opened() }
    }
}
