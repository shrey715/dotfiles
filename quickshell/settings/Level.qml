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
    property string note             // a second line, such as why it has no effect for now
    property bool idle: false        // it can't be set for now
    width: parent?.width ?? 0
    height: 46
    Column {
        x: 10
        width: root.width - root.wide - 26
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; text: root.name; opacity: root.idle ? 0.5 : 1 }
        Label { width: parent.width; visible: text !== ""; text: root.note; size: 12; color: Theme.soft }
    }
    Slider {
        id: slide
        enabled: !root.idle
        opacity: root.idle ? 0.4 : 1
        Fade on opacity {}
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: root.wide
        value: (Prefs.now[root.setting] - root.low) / (root.high - root.low)
        said: Prefs.now[root.setting] + root.unit
        icon: Icons.even
        onMoved: value => Prefs.set(root.setting, Number((Math.round((root.low + value * (root.high - root.low)) / root.step) * root.step).toFixed(2)))
    }
}
