import QtQuick
import qs

// A box for a password, with a button to send it.
Rectangle {
    id: root
    property alias hint: hint.text
    property alias text: input.text
    property bool hidden: true
    signal accepted(text: string)
    function focusIt(): void { input.forceActiveFocus(); }
    height: 40
    radius: Theme.knob(height)
    color: Theme.raised
    border { width: 1.5; color: input.activeFocus ? Theme.ink : "transparent" }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 14; rightMargin: 48 }
        verticalAlignment: Text.AlignVCenter
        clip: true
        activeFocusOnTab: true
        echoMode: root.hidden ? TextInput.Password : TextInput.Normal
        passwordCharacter: "●"
        color: Theme.ink
        selectionColor: Theme.ink
        selectedTextColor: Theme.ground
        font { family: Theme.font; pixelSize: root.hidden && text ? 12 : 14 }
        onAccepted: if (text) { root.accepted(text); clear(); }
        Label { id: hint; anchors.verticalCenter: parent.verticalCenter; visible: !input.text; color: Theme.soft }
    }
    Button { anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } size: 30; icon: Icons.more; on: input.text !== ""; onTapped: input.accepted() }
}
