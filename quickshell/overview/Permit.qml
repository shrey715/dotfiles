pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.parts
import qs.services as Services

// Asks for your password over everything, while the screens fade. No other window gets the keys meanwhile.
PanelWindow {
    id: root
    required property string monitor
    readonly property var flow: Services.Permit.flow
    readonly property bool on: Services.Permit.asking
    property bool alive: false
    property bool here: false              // on the screen you were on when it came
    property string message: ""            // stays while it fades

    visible: alive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "permit"
    WlrLayershell.keyboardFocus: on && here ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onOnChanged: {
        if (!on) return;
        Ui.close();
        here = Ui.here === monitor;
        message = flow.message;
        alive = true;
        word.text = "";
        word.focusIt();
    }
    Connections { target: root.flow; function onAuthenticationFailed(): void { nudge.restart(); word.focusIt(); } }

    Item {
        anchors.fill: parent
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad; onRunningChanged: if (!running && !root.on) { root.alive = false; word.text = ""; } } }
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.86 }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Rectangle {
            visible: root.here
            anchors.centerIn: parent
            width: 420
            height: inside.height + 48
            radius: Theme.r(30)
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            transform: Translate { id: shift }
            SequentialAnimation {
                id: nudge
                NumberAnimation { target: shift; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: shift; property: "x"; to: 10; duration: 80 }
                NumberAnimation { target: shift; property: "x"; to: 0; duration: 90 }
            }
            Column {
                id: inside
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 16
                Icon { path: Icons.shield; size: 30; color: root.flow?.failed ? Theme.alert : Theme.ink }
                Label { width: parent.width; text: root.message; size: 15; strong: true; wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight }
                Secret {
                    id: word
                    width: parent.width
                    hidden: !(root.flow?.responseVisible ?? false)
                    hint: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                    onAccepted: text => Services.Permit.answer(text)
                    Keys.onEscapePressed: Services.Permit.refuse()
                }
                Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; size: 13; color: root.flow?.failed || root.flow?.supplementaryIsError ? Theme.alert : Theme.soft; text: root.flow?.supplementaryMessage || (root.flow?.failed ? "Incorrect password" : "") }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    Pick { text: "Cancel"; onTapped: Services.Permit.refuse() }
                    Pick { text: "Authenticate"; on: word.text !== ""; onTapped: if (word.text) { Services.Permit.answer(word.text); word.text = ""; } }
                }
            }
        }
    }
}
