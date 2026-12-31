pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Widgets
import qs
import qs.notches
import qs.parts
import qs.services

// The lock screen's card: time and music on the left, you on the right.
Item {
    id: root
    property bool busy: false
    property string wrong: ""
    signal entered(password: string)
    property alias time: time        // on its way from the desktop and back, lock.qml draws it

    readonly property string person: Quickshell.env("USER") ?? ""
    readonly property string network: Networking.devices.values.find(d => d.type === DeviceType.Wifi)?.networks.values.find(n => n.connected)?.name ?? ""

    function shake(): void { field.clear(); nudge.restart(); }
    function focusField(): void { field.forceActiveFocus(); }

    implicitWidth: 836
    implicitHeight: 410

    Rectangle { anchors.fill: parent; radius: 40; color: Theme.ground }
    SystemClock { id: clock; precision: SystemClock.Seconds }

    // ---- time and music

    Rectangle {
        x: 16; y: 16
        width: 440; height: 324
        radius: 26
        color: Theme.card

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Media.player ? 32 : 78
            spacing: 16
            Dots {
                id: time
                rolls: true
                anchors.horizontalCenter: parent.horizontalCenter
                text: Prefs.clock(clock.date)
                pitch: 13
                dot: 10
                unlit: 0.07
                colon: Qt.alpha(Theme.second, clock.seconds % 2 ? 0.35 : 1)
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 3
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, "dddd, d MMMM"); size: 17 }
            }
        }
        Rectangle {
            visible: Media.player !== null
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
            width: parent.width - 32
            height: 92
            radius: 20
            color: Theme.ground
            Player { anchors.fill: parent }
        }
    }

    // ---- you

    Rectangle {
        x: 468; y: 16
        width: 352; height: 324
        radius: 26
        color: Theme.card
        transform: Translate { id: shift }
        SequentialAnimation {
            id: nudge
            NumberAnimation { target: shift; property: "x"; to: -12; duration: 50 }
            NumberAnimation { target: shift; property: "x"; to: 10; duration: 80 }
            NumberAnimation { target: shift; property: "x"; to: -6; duration: 70 }
            NumberAnimation { target: shift; property: "x"; to: 0; duration: 60 }
        }

        // A ring of dots around the picture. They light up one after the other while the password is checked.
        Item {
            id: face
            anchors.horizontalCenter: parent.horizontalCenter
            y: 26
            width: 124; height: 124
            property int step: 0
            Timer { interval: 40; repeat: true; running: root.busy; onTriggered: face.step = (face.step + 1) % 36 }

            Repeater {
                model: 36
                Rectangle {
                    required property int index
                    readonly property real turn: index / 36 * 2 * Math.PI
                    x: 62 + Math.sin(turn) * 59 - 2
                    y: 62 - Math.cos(turn) * 59 - 2
                    width: 4; height: 4; radius: 2
                    color: root.wrong ? Theme.alert : root.busy ? Qt.alpha(Theme.ink, 1 - ((face.step - index + 36) % 36) / 40) : index < field.length * 3 ? Theme.ink : Qt.alpha(Theme.ink, 0.22)
                    Behavior on color { ColorAnimation { duration: Theme.t(90) } }
                }
            }
            ClippingRectangle {
                anchors { fill: parent; margins: 12 }
                radius: 50
                color: Theme.raised
                Label { anchors.centerIn: parent; text: root.person.charAt(0).toUpperCase(); size: 40; strong: true }
                Image { anchors.fill: parent; source: "file://" + Quickshell.env("HOME") + "/.face"; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(200, 200) }
            }
        }
        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 162; text: root.person; size: 19; strong: true }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 206
            width: 296; height: 48
            radius: field.text ? 24 : 16
            color: Theme.raised
            border { width: 1.5; color: root.wrong ? Theme.alert : field.text ? Theme.ink : "transparent" }
            Glide on radius {}
            Behavior on border.color { ColorAnimation { duration: Theme.fast } }

            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 20; rightMargin: 52 }
                verticalAlignment: Text.AlignVCenter
                focus: true
                clip: true
                enabled: !root.busy
                echoMode: TextInput.Password
                passwordCharacter: "●"
                passwordMaskDelay: 0
                color: Theme.ink
                selectionColor: Theme.ink
                selectedTextColor: Theme.ground
                font { family: Theme.font; pixelSize: 13; letterSpacing: 3 }
                onAccepted: if (text) root.entered(text)
                Keys.onEscapePressed: clear()
                Label { anchors.verticalCenter: parent.verticalCenter; visible: !field.text; text: "Password"; color: Theme.soft }
            }
            Button {
                anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                size: 34
                icon.name: Icons.more
                on: field.text !== ""
                onClicked: field.accepted()
            }
        }
        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 272; text: root.wrong; size: 13; color: root.wrong ? Theme.alert : Theme.soft }
    }

    // ---- along the bottom

    Row {
        x: 16; y: 356
        spacing: 8
        Chip { visible: Power.present; icon: Power.plugged ? Icons.bolt : Icons.leaf; tone: Power.low ? Theme.alert : Theme.ink; text: Power.percent + "%" }
        Chip { icon: root.network ? Icons.wifi : Icons.wifiOff; text: root.network || "Offline" }
    }
    Row {
        id: keys
        property string sure: ""
        anchors { right: parent.right; rightMargin: 16 }
        y: 356
        spacing: 8
        Timer { id: calm; interval: 2500; onTriggered: keys.sure = "" }
        Repeater {
            model: [
                { name: "Sleep", icon: Icons.moon, run: ["systemctl", "suspend"] },
                { name: "Restart", icon: Icons.again, run: ["systemctl", "reboot"], ask: true },
                { name: "Power off", icon: Icons.power, run: ["systemctl", "poweroff"], ask: true }
            ]
            Rectangle {
                id: key
                required property var modelData
                readonly property bool asking: keys.sure === modelData.name
                width: asking ? words.implicitWidth + 28 : 38
                height: 38
                radius: 19
                clip: true
                color: asking ? Theme.alert : over.hovered ? Theme.raised : Theme.card
                Glide on width {}
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Icon { anchors.centerIn: parent; path: key.modelData.icon; visible: !key.asking }
                Label { id: words; anchors.centerIn: parent; visible: key.asking; text: key.modelData.name + "?"; size: 13; strong: true; color: Theme.ground }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        if (key.modelData.ask && !key.asking) { keys.sure = key.modelData.name; calm.restart(); return; }
                        keys.sure = "";
                        Quickshell.execDetached(key.modelData.run);
                    }
                }
            }
        }
    }
}
