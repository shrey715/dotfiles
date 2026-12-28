pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// A tile the way a preset would draw it: its colors, corners, outline and numbers. Wide, it has a button and a bar too.
Rectangle {
    id: root
    property var look: ({})
    property bool wide: false
    readonly property var full: Object.assign({}, Prefs.standard, look)
    readonly property color ink: full.ink
    readonly property color tint: full.tint
    readonly property color accent: full.fillOn ? tint : ink
    readonly property bool thin: full.digits === "thin"
    function r(n: real): real { return Math.round(n * full.round); }
    width: wide ? 300 : 84
    height: wide ? 132 : 84
    radius: Math.min(r(30), height / 2)
    color: Qt.alpha(full.ground, Math.max(0.6, full.deskGlass))
    border { width: full.hair || 1; color: full.hair ? Qt.alpha(full.lineTone || full.ink, 0.75) : Qt.alpha(ink, 0.08) }
    Behavior on width { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }

    component Figures: Item {
        id: figures
        property string text
        property int pitch: 5
        implicitWidth: root.thin ? slim.implicitWidth : dotted.implicitWidth
        implicitHeight: pitch * 7
        Text { id: slim; visible: root.thin; anchors.verticalCenter: parent.verticalCenter; text: figures.text; color: root.ink; font { family: Theme.font; pixelSize: figures.pitch * 8.6; weight: Font.Light } }
        Dots { id: dotted; visible: !root.thin; dotted: true; text: figures.text; pitch: figures.pitch; dot: figures.pitch * 0.82; unlit: 0; color: root.ink; colon: root.tint }
    }
    Figures { visible: !root.wide; anchors.centerIn: parent; text: "28"; pitch: 5 }
    Item {
        visible: root.wide
        anchors { fill: parent; margins: 22 }
        Figures { text: "10:42"; pitch: 7 }
        Row {
            anchors.bottom: parent.bottom
            spacing: 8
            Rectangle { width: 74; height: 28; radius: Math.min(14, root.r(14)); color: root.accent; Rectangle { anchors.centerIn: parent; width: 26; height: 4; radius: 2; color: root.full.ground } }
            Rectangle { width: 74; height: 28; radius: Math.min(14, root.r(10)); color: Qt.alpha(root.ink, 0.16); Rectangle { anchors.centerIn: parent; width: 26; height: 4; radius: 2; color: root.ink } }
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 11 }
            spacing: 3
            Repeater { model: 9; Rectangle { required property int index; width: 5; height: 5; radius: 2.5; color: index < 5 ? root.ink : index === 5 ? root.tint : Qt.alpha(root.ink, 0.2) } }
        }
    }
}
