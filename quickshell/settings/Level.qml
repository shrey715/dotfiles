import QtQuick
import qs
import qs.parts
import qs.services

// A setting on a scale, from `low` to `high` in steps.
Line {
    id: root
    property real low: 0
    property real high: 1
    property real step: 1
    property string unit: ""
    property int wide: 300           // of the slider
    property alias icon: slide.icon
    property var shown: Prefs.now[setting]      // what stands beside it
    Slider {
        id: slide
        anchors.verticalCenter: parent.verticalCenter
        bare: true
        width: root.wide
        value: (Prefs.now[root.setting] - root.low) / (root.high - root.low)
        said: root.shown + root.unit
        onMoved: value => Prefs.set(root.setting, Number((Math.round((root.low + value * (root.high - root.low)) / root.step) * root.step).toFixed(2)))
    }
}
