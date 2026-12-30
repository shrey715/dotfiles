pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts

// How everything that asks something is laid out: the file it is about and the question at the top, then what there is to choose,
// and the buttons at the bottom right. What it does is always the last one, and Enter does the same.
FocusScope {
    id: root
    property var f: null                        // the file it is about
    property string icon: ""                    // or an icon
    property string title
    property string note
    property string yes                         // what it does
    property string no: "Cancel"
    property bool bad: false                    // it can't be undone, or replaces something
    property bool good: true                    // it can be done
    property bool bare: false                   // there is nothing to choose
    property var also: []                       // other ways, as { text, run }
    property alias corner: corner.data          // at the bottom left
    default property alias inner: inside.data
    signal accepted
    signal gone
    implicitHeight: all.height + 40
    height: implicitHeight
    function accept(): void { if (good && yes) accepted(); }
    Keys.onReturnPressed: accept()
    Keys.onEnterPressed: accept()
    Column {
        id: all
        x: 20; y: 20
        width: parent.width - 40
        spacing: 16
        Item {
            width: parent.width
            height: Math.max(face.visible ? 44 : 0, words.height)
            Rectangle {
                id: face
                visible: root.f !== null || root.icon !== ""
                width: 44; height: 44
                radius: Theme.r(12)
                color: Theme.card
                clip: true
                Picture { anchors { fill: parent; margins: root.f && !file ? 0 : 3 } visible: root.f !== null; f: root.f }
                Icon { anchors.centerIn: parent; visible: root.f === null; path: root.icon; size: 20; color: root.bad ? Theme.alert : Theme.ink }
            }
            Column {
                id: words
                x: face.visible ? 58 : 0
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Label { width: parent.width; text: root.title; size: 16; strong: true; value: false; wrapMode: Text.Wrap; maximumLineCount: 3 }
                Label { width: parent.width; visible: text !== ""; text: root.note; size: 13; value: false; color: Theme.soft; wrapMode: Text.Wrap; maximumLineCount: 4 }
            }
        }
        Column { id: inside; width: parent.width; spacing: 12; visible: !root.bare }
        Item {
            width: parent.width
            height: 34
            Item { id: corner; height: parent.height; width: childrenRect.width }
            Row {
                anchors.right: parent.right
                spacing: 8
                component Act: Rectangle {
                    id: act
                    property string text
                    property bool main: false
                    signal tapped
                    width: Math.max(76, said.implicitWidth + 28)
                    height: 34
                    radius: Theme.r(12)
                    color: main ? root.bad ? Theme.alert : Theme.accent : on.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                    opacity: !main || root.good ? on.hovered && main ? 0.9 : 1 : 0.4
                    scale: hold.pressed ? 0.96 : 1
                    Glide on scale { time: 0.14 }
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Label { id: said; anchors.centerIn: parent; text: act.text; size: 13; strong: true; color: act.main ? Theme.ground : Theme.ink }
                    HoverHandler { id: on; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: hold; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: act.tapped() }
                }
                Act { visible: root.no !== ""; text: root.no; onTapped: root.gone() }
                Repeater { model: root.also; Act { required property var modelData; text: modelData.text; onTapped: modelData.run() } }
                Act { visible: root.yes !== ""; main: true; text: root.yes; onTapped: root.accept() }
            }
        }
    }
}
