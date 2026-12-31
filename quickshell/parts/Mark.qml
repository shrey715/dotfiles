import QtQuick
import qs

// The line around what the keyboard is on: `Mark { on: root.visualFocus }`, in the ground of a control. Qt sets visualFocus
// only when Tab or an arrow went there, so a click never shows it. It lies inside, because lists cut off what is outside.
Rectangle {
    property bool on: false
    property color ground: "transparent"        // what it is drawn on, when that is a strong color
    anchors.fill: parent
    radius: parent?.radius ?? 0
    color: "transparent"
    border { width: 1.5; color: ground.a > 0.5 && Theme.weight(ground) > 0.3 ? Theme.over(ground) : Theme.ink }
    visible: on
    z: 1
}
