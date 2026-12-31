pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts

// How everything that asks something is laid out: the file it is about beside the question, then what there is to choose,
// and the buttons at the bottom right. What it does is always the last one, and Enter does the same.
FocusScope {
    id: root
    property var f: null                        // the file it is about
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
    implicitHeight: all.height + 44
    height: implicitHeight
    function accept(): void { if (good && yes) accepted(); }
    // Not while it is held down: the next question would be answered as well.
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) accept(); }
    Keys.onEnterPressed: event => { if (!event.isAutoRepeat) accept(); }
    Column {
        id: all
        x: 22; y: 22
        width: parent.width - 44
        spacing: 16
        Item {
            width: parent.width
            height: Math.max(face.visible ? 48 : 0, words.height)
            Picture { id: face; visible: root.f !== null; width: 48; height: 48; f: root.f; behind: Theme.card }
            Column {
                id: words
                x: face.visible ? 62 : 0
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Label { width: parent.width; text: root.title; size: 17; strong: true; value: false; wrapMode: Text.Wrap; maximumLineCount: 3 }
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
                component Act: Pick { implicitWidth: Math.max(76, implicitContentWidth); implicitHeight: 34; room: 28 }
                Act { visible: root.no !== ""; text: root.no; onClicked: root.gone() }
                Repeater { model: root.also; Act { required property var modelData; text: modelData.text; onClicked: modelData.run() } }
                Act { visible: root.yes !== ""; highlighted: true; bad: root.bad; enabled: root.good; text: root.yes; onClicked: root.accept() }
            }
        }
    }
}
