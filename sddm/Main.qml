pragma ComponentBehavior: Bound

import QtQuick

// The login screen, to match the lock screen. SDDM gives it: sddm, userModel, sessionModel, config, primaryScreen.
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: ground

    readonly property color ground: "#000000"
    readonly property color card: "#131313"
    readonly property color raised: "#262626"
    readonly property color ink: "#f4f4f2"
    readonly property color soft: "#9c9c9a"
    readonly property color red: "#f2383c"

    property int session: Math.max(0, sessionModel.lastIndex)
    property string desktop: ""
    property string first: ""      // the first account, when nobody has logged in yet
    property bool busy: false
    property string wrong: ""
    property date now: new Date()

    function login(): void {
        if (busy || !person.text) return;
        wrong = "";
        busy = true;
        // Never leave someone waiting for an answer that doesn't come.
        late.restart();
        sddm.login(person.text, password.text, session);
    }
    Timer { id: late; interval: 15000; onTriggered: { root.busy = false; root.wrong = "No response"; } }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.now = new Date() }
    Connections {
        target: sddm
        function onLoginFailed(): void { late.stop(); root.busy = false; root.wrong = "Incorrect password"; password.clear(); password.forceActiveFocus(); nudge.restart(); }
        function onLoginSucceeded(): void { late.stop(); fade.start(); }
    }

    FontLoader { id: regular; source: "Regular.ttf" }
    FontLoader { source: "SemiBold.ttf" }
    component Words: Text {
        property int size: 14
        property bool strong: false
        color: root.ink
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font { family: regular.name; pixelSize: size; weight: strong ? Font.DemiBold : Font.Normal }
    }

    Image { anchors.fill: parent; source: config.background || "background.jpg"; fillMode: Image.PreserveAspectCrop }
    MouseArea { anchors.fill: parent; onClicked: { list.open = false; password.forceActiveFocus(); } }

    Item {
        id: all
        visible: typeof primaryScreen === "undefined" || primaryScreen
        anchors.centerIn: parent
        width: 836
        height: 410
        // The same size to the eye on every screen
        scale: Math.max(0.6, Math.min(root.width / 1920, root.height / 1080))
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: 320; easing.type: Easing.OutQuad }
        NumberAnimation { id: fade; target: all; property: "opacity"; to: 0; duration: 220 }

        Rectangle { anchors.fill: parent; radius: 40; color: root.ground }

        // ---- time

        Rectangle {
            x: 16; y: 16
            width: 440; height: 324
            radius: 26
            color: root.card
            Column {
                anchors.centerIn: parent
                spacing: 18
                Dots { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(root.now, "HH:mm"); pitch: 13; dot: 10; unlit: 0.07; colon: Qt.alpha(root.red, root.now.getSeconds() % 2 ? 0.35 : 1) }
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 3
                    Words { anchors.horizontalCenter: parent.horizontalCenter; text: root.now.toLocaleDateString(Qt.locale("en_GB"), "dddd, d MMMM"); size: 17 }
                    Words { anchors.horizontalCenter: parent.horizontalCenter; text: sddm.hostName ?? ""; size: 14; color: root.soft }
                }
            }
        }

        // ---- you

        Rectangle {
            x: 468; y: 16
            width: 352; height: 324
            radius: 26
            color: root.card
            transform: Translate { id: shift }
            SequentialAnimation {
                id: nudge
                NumberAnimation { target: shift; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: shift; property: "x"; to: 10; duration: 80 }
                NumberAnimation { target: shift; property: "x"; to: -6; duration: 70 }
                NumberAnimation { target: shift; property: "x"; to: 0; duration: 60 }
            }

            Item {
                id: face
                anchors.horizontalCenter: parent.horizontalCenter
                y: 22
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
                        color: root.wrong ? root.red : root.busy ? Qt.alpha(root.ink, 1 - ((face.step - index + 36) % 36) / 40) : index < password.length * 3 ? root.ink : Qt.alpha(root.ink, 0.22)
                        Behavior on color { ColorAnimation { duration: 90 } }
                    }
                }
                // Cut to a circle by drawing, which needs no extra modules here
                Canvas {
                    id: round
                    anchors { fill: parent; margins: 12 }
                    renderTarget: Canvas.Image
                    property string file: Qt.resolvedUrl("face.png")
                    Component.onCompleted: loadImage(file)
                    onImageLoaded: requestPaint()
                    onPaint: {
                        const c = getContext("2d");
                        c.reset();
                        c.beginPath();
                        c.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI);
                        c.closePath();
                        c.fillStyle = root.raised;
                        c.fill();
                        if (!isImageLoaded(file)) return;
                        c.clip();
                        c.drawImage(file, 0, 0, width, height);
                    }
                }
            }

            component Box: Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 296; height: 46
                color: root.raised
            }

            // The name can be changed, for another account.
            TextInput {
                id: person
                anchors.horizontalCenter: parent.horizontalCenter
                y: 158
                width: 296
                horizontalAlignment: TextInput.AlignHCenter
                text: userModel.lastUser || root.first
                color: root.ink
                selectionColor: root.ink
                selectedTextColor: root.ground
                font { family: regular.name; pixelSize: 19; weight: Font.DemiBold }
                KeyNavigation.tab: password
                onAccepted: password.forceActiveFocus()
                Words { anchors.centerIn: parent; visible: !person.text; text: "Username"; size: 17; color: root.soft }
            }
            Box {
                y: 206
                radius: password.text ? 23 : 15
                border { width: 1.5; color: root.wrong ? root.red : password.text ? root.ink : "transparent" }
                Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on border.color { ColorAnimation { duration: 140 } }
                TextInput {
                    id: password
                    anchors { fill: parent; leftMargin: 20; rightMargin: 52 }
                    verticalAlignment: Text.AlignVCenter
                    focus: true
                    clip: true
                    enabled: !root.busy
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    color: root.ink
                    selectionColor: root.ink
                    selectedTextColor: root.ground
                    font { family: regular.name; pixelSize: 13; letterSpacing: 3 }
                    KeyNavigation.tab: person
                    onTextEdited: root.wrong = ""
                    onAccepted: root.login()
                    Keys.onEscapePressed: clear()
                    Words { anchors.verticalCenter: parent.verticalCenter; visible: !password.text; text: "Password"; color: root.soft }
                }
                Rectangle {
                    anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                    width: 32; height: 32; radius: password.text ? 16 : 11
                    color: password.text ? root.ink : "#333333"
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on radius { NumberAnimation { duration: 200 } }
                    Glyph { anchors.centerIn: parent; path: "M8 4.5L13.5 10L8 15.5"; size: 16; color: password.text ? root.ground : root.ink }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login() }
                }
            }
            Words { anchors.horizontalCenter: parent.horizontalCenter; y: 270; text: root.wrong || (keyboard.capsLock ? "Caps Lock is on" : ""); size: 13; color: root.wrong || keyboard.capsLock ? root.red : root.soft }
        }

        // ---- along the bottom: which desktop, and power

        Rectangle {
            x: 16; y: 356
            width: named.implicitWidth + 58; height: 38; radius: 19
            color: over.containsMouse || list.open ? root.raised : root.card
            Behavior on color { ColorAnimation { duration: 140 } }
            Glyph { x: 15; anchors.verticalCenter: parent.verticalCenter; path: "M3.5 4.5H16.5V13.5H3.5ZM7.5 16.5H12.5"; size: 16 }
            Words { id: named; x: 40; anchors.verticalCenter: parent.verticalCenter; text: root.desktop || "Desktop"; size: 13 }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: list.open = !list.open }
        }
        Rectangle {
            id: list
            property bool open: false
            x: 16
            y: 356 - height - 8
            width: 250
            height: names.count * 38 + 12
            radius: 20
            color: root.raised
            opacity: open ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Column {
                x: 6; y: 6
                Repeater {
                    id: names
                    model: sessionModel
                    Rectangle {
                        id: one
                        required property int index
                        required property string name
                        readonly property bool mine: root.session === index
                        onMineChanged: if (mine) root.desktop = name
                        Component.onCompleted: if (mine) root.desktop = name
                        width: 238; height: 38; radius: 14
                        color: root.session === index ? root.ink : touch.containsMouse ? "#3a3a3a" : "transparent"
                        Words { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 210; text: one.name; size: 13; color: root.session === one.index ? root.ground : root.ink }
                        MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; enabled: list.open; cursorShape: Qt.PointingHandCursor; onClicked: { root.session = one.index; list.open = false; password.forceActiveFocus(); } }
                    }
                }
            }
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
                    { name: "Sleep", icon: "M15.8 12.2A6.6 6.6 0 1 1 8 4.1A5.4 5.4 0 0 0 15.8 12.2Z", run: () => sddm.suspend(), can: sddm.canSuspend, ask: false },
                    { name: "Restart", icon: "M15.8 8A6.4 6.4 0 1 0 16.4 11.2M16.3 3.8V8.2H11.9", run: () => sddm.reboot(), can: sddm.canReboot, ask: true },
                    { name: "Power off", icon: "M10 3V9.5M6 5.4A6.4 6.4 0 1 0 14 5.4", run: () => sddm.powerOff(), can: sddm.canPowerOff, ask: true }
                ]
                Rectangle {
                    id: key
                    required property var modelData
                    readonly property bool asking: keys.sure === modelData.name
                    visible: modelData.can !== false
                    width: asking ? words.implicitWidth + 28 : 38
                    height: 38; radius: 19
                    clip: true
                    color: asking ? root.red : on.containsMouse ? root.raised : root.card
                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Glyph { anchors.centerIn: parent; path: key.modelData.icon; visible: !key.asking }
                    Words { id: words; anchors.centerIn: parent; visible: key.asking; text: key.modelData.name + "?"; size: 13; strong: true; color: root.ground }
                    MouseArea {
                        id: on
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (key.modelData.ask && !key.asking) { keys.sure = key.modelData.name; calm.restart(); return; }
                            keys.sure = "";
                            key.modelData.run();
                        }
                    }
                }
            }
        }
    }
    Repeater {
        model: userModel
        Item { required property int index; required property string name; Component.onCompleted: if (index === 0) root.first = name }
    }
    Component.onCompleted: password.forceActiveFocus()
}
