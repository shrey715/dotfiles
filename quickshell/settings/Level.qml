import QtQuick
import qs
import qs.parts
import qs.services

// A setting on a scale, from `low` to `high` in steps.
Item {
    id: root
    property string name
    property string setting
    property real low: 0
    property real high: 1
    property real step: 1
    property string unit: ""
    property int wide: 380           // of the slider
    property alias icon: slide.icon
    width: parent?.width ?? 0
    height: 46
    Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: root.name }
    Slider {
        id: slide
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: root.wide
        value: (Prefs.now[root.setting] - root.low) / (root.high - root.low)
        said: Prefs.now[root.setting] + root.unit
        icon: Icons.even
        onMoved: value => Prefs.set(root.setting, Number((Math.round((root.low + value * (root.high - root.low)) / root.step) * root.step).toFixed(2)))
    }
}
