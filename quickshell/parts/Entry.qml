import QtQuick
import qs

// A row in a settings list: icon, name, note, and something on the right. What is under `more` folds out.
Rectangle {
    id: root
    property alias icon: icon.path
    property string picture            // instead of the icon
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
    radius: Theme.row(18)
    clip: true
    color: open ? Theme.card : hover.hovered && !dim ? Qt.alpha(Theme.raised, 0.55) : "transparent"
    Glide on height {}
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    HoverHandler { id: hover }
    Item {
        width: parent.width
        height: 56
        opacity: root.dim ? 0.5 : 1
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.tapped() }
        Icon { id: icon; visible: !root.picture; x: 14; anchors.verticalCenter: parent.verticalCenter; size: 19; color: Theme.soft }
        Image { visible: root.picture !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; source: root.picture; sourceSize: Qt.size(56, 56) }
        Column {
            x: 50
            width: parent.width - x - side.width - 26
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: root.name; value: false }
            Swap { width: parent.width; visible: words !== ""; words: root.note; size: 12; color: root.bad ? Theme.alert : Theme.soft }
        }
    }
    Row { id: side; anchors { right: parent.right; rightMargin: 14 } height: 56; spacing: 6 }
    Item { id: more; x: 14; y: 56; width: parent.width - 28; height: childrenRect.height; opacity: root.open ? 1 : 0; visible: opacity > 0; Fade on opacity { come: 200 } }
}
