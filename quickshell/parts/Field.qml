import QtQuick
import QtQuick.Templates as T
import qs

// A box to type in: Qt's TextField, drawn our way. For more than one line there is Area.qml.
T.TextField {
    id: root
    property bool code: false
    property color line: activeFocus ? Theme.ink : "transparent"
    implicitWidth: 200
    implicitHeight: 40
    leftPadding: 14
    rightPadding: 14
    verticalAlignment: TextInput.AlignVCenter
    clip: true
    color: Theme.ink
    selectionColor: Theme.ink
    selectedTextColor: Theme.ground
    placeholderTextColor: Qt.alpha(Theme.soft, 0.75)
    font { family: code ? Theme.mono : Theme.font; pixelSize: 14 }
    background: Rectangle {
        radius: Theme.knob(height)
        color: Theme.raised
        border { width: 1.5; color: root.line; Behavior on color { ColorAnimation { duration: Theme.fast } } }
    }
    Label { visible: !root.text && !root.preeditText; x: root.leftPadding; width: parent.width - 2 * x; anchors.verticalCenter: parent.verticalCenter; text: root.placeholderText; color: root.placeholderTextColor }
    // Qt says `accepted` and lets the key go on, to whatever this lies in.
    Keys.priority: Keys.AfterItem
    Keys.onPressed: event => { if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) event.accepted = true; }
}
