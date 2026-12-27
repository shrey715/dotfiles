import QtQuick
import qs

// A row in a settings list: icon, name, note, and something on the right. What is under `more` folds out.
Rectangle {
    id: root
    property alias icon: icon.path
    property string name
    property string note
    property bool bad: false            // the note is a problem
    property bool on: false
    property bool dim: false
    property bool open: false
    property alias side: side.data
    default property alias more: more.data
    signal tapped

    width: parent?.width ?? Theme.panel
    height: 56 + (open ? more.childrenRect.height + 14 : 0)
    radius: Theme.round
    clip: true
    color: hover.hovered && !dim ? Qt.lighter(Theme.card, 1.35) : Theme.card
    Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    HoverHandler { id: hover }
    Item {
        width: parent.width
        height: 56
        opacity: root.dim ? 0.5 : 1
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.tapped() }
        Icon { id: icon; x: 18; anchors.verticalCenter: parent.verticalCenter; size: 19 }
        Column {
            x: 50
            width: parent.width - x - side.width - 26
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: root.name; strong: true }
            Swap { width: parent.width; visible: words !== ""; words: root.note; size: 12; color: root.bad ? Theme.alert : Theme.soft }
        }
    }
    Row { id: side; anchors { right: parent.right; rightMargin: 14 } height: 56; spacing: 6 }
    Item { id: more; x: 14; y: 56; width: parent.width - 28; height: childrenRect.height; opacity: root.open ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 200 } } }
}
