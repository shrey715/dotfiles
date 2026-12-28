pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// How bright everything is: the laptop, monitors, the keyboard, and warmer colors.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    Component.onCompleted: { Brightness.refresh(); Night.refresh(); }

    component Bar: Rectangle {
        id: bar
        property string name
        property alias value: slide.value
        property alias icon: slide.icon
        property alias said: slide.said
        signal moved(value: real)
        width: root.width
        height: 88
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Label { x: 18; y: 12; text: bar.name; size: 13; strong: true }
        Slider { id: slide; x: 12; y: 36; width: parent.width - 24; icon: Icons.sun; onMoved: value => bar.moved(value) }
    }
    Bar { name: "Laptop"; value: Brightness.value; onMoved: value => Brightness.set(value) }
    Repeater {
        model: ScriptModel { values: Brightness.others; objectProp: "bus" }
        Bar { required property var modelData; readonly property var it: Brightness.others.find(o => o.bus === modelData.bus) ?? modelData; name: it.name; icon: Icons.screen; value: it.value; onMoved: value => Brightness.setOther(it.bus, value) }
    }
    Rectangle {
        visible: Brightness.keys >= 0
        width: root.width
        height: 92
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Label { x: 18; y: 12; text: "Keyboard"; size: 13; strong: true }
        Tabs { x: 12; y: 40; width: parent.width - 24; color: Theme.raised; names: ["Off", "Low", "Medium", "High"].slice(0, Brightness.keysMost + 1); current: Math.max(0, Brightness.keys); onPicked: index => Brightness.light(index) }
    }
    Entry { icon: Icons.warm; name: "Night light"; onTapped: Night.toggle(); side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Night.on; onToggled: Night.toggle() } }
    Bar {
        visible: Night.on
        name: "Temperature"
        icon: Icons.warm
        value: 1 - (Prefs.now.nightWarmth - 2500) / 4000
        said: Prefs.now.nightWarmth + "K"
        onMoved: value => { Prefs.set("nightWarmth", Math.round((6500 - value * 4000) / 100) * 100); Night.preview(); }
    }
}
