import QtQuick
import qs

// A box for a password, with a button to send it. `given` hands it over, and the box is empty again.
Field {
    id: root
    property bool hidden: true
    signal given(text: string)
    function focusIt(): void { forceActiveFocus(); }
    function send(): void { if (!text) return; given(text); clear(); }
    rightPadding: 48
    echoMode: hidden ? TextInput.Password : TextInput.Normal
    passwordCharacter: "●"
    font.pixelSize: hidden && text ? 12 : 14
    onAccepted: send()
    Button { anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } size: 30; icon.name: Icons.more; text: "Continue"; on: root.text !== ""; onClicked: root.send() }
}
