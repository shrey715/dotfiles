import QtQuick
import QtQuick.Templates as T
import qs

// Qt's scroll bar in our look: `T.ScrollBar.vertical: Rail {}`. It is there while the list moves or the pointer is near, and
// can be dragged. `shown` keeps it there for something else.
T.ScrollBar {
    id: root
    property bool shown: false
    readonly property bool near: hovered || pressed
    implicitWidth: 14
    implicitHeight: 14
    padding: 4
    topPadding: 8
    bottomPadding: 8
    minimumSize: 0.06
    visible: size < 1 && policy !== T.ScrollBar.AlwaysOff
    contentItem: Item {
        implicitWidth: 6
        implicitHeight: 6
        Rectangle {
            anchors { right: parent.right; bottom: parent.bottom }
            width: root.horizontal ? parent.width : root.near ? 6 : 4
            height: root.horizontal ? root.near ? 6 : 4 : parent.height
            radius: 3
            color: root.near ? Theme.soft : Theme.raised
            opacity: root.active || root.near || root.shown ? 1 : 0.55
            Behavior on color { ColorAnimation { duration: Theme.t(120) } }
            Fade on opacity { go: 300 }
        }
    }
}
