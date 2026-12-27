import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs
import qs.lock

// The lock screen, as a program of its own: saving a file of the bar can't disturb it.
// It locks when it starts and ends when the password was right. ~/.config/hypr/scripts/lock runs it.
ShellRoot {
    id: root
    property bool busy: false
    property string wrong: ""
    property string password: ""
    signal refused

    settings.watchFiles: false

    PamContext {
        id: pam
        config: "hyprlock"
        onPamMessage: if (responseRequired) { respond(root.password); root.password = ""; }
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                session.locked = false;
                leave.start();
                return;
            }
            root.busy = false;
            root.wrong = result === PamResult.MaxTries ? "Too many attempts" : result === PamResult.Failed ? "Incorrect password" : "Authentication unavailable";
            root.refused();
        }
    }
    function check(text: string): void {
        if (busy) return;
        wrong = "";
        password = text;
        busy = true;
        if (!pam.start()) { busy = false; password = ""; wrong = "Authentication unavailable"; }
    }
    // Hyprland has to hear about the unlock before this ends.
    Timer { id: leave; interval: 150; onTriggered: Qt.quit() }

    WlSessionLock {
        id: session
        locked: true

        WlSessionLockSurface {
            id: surface
            color: Theme.ground

            Image {
                id: picture
                anchors.fill: parent
                source: "file://" + Quickshell.env("HOME") + "/.config/wallpaper.jpg"
                sourceSize: Qt.size(960, 540)
                fillMode: Image.PreserveAspectCrop
                visible: false
            }
            MultiEffect { anchors.fill: parent; source: picture; blurEnabled: true; blur: 1; blurMax: 40; brightness: -0.1 }

            MouseArea { anchors.fill: parent; onClicked: card.focusField() }
            Card {
                id: card
                anchors.centerIn: parent
                scale: Math.min(1, surface.width / 1000)
                busy: root.busy
                wrong: root.wrong
                onEntered: password => root.check(password)
                Component.onCompleted: focusField()
                Connections { target: root; function onRefused(): void { card.shake(); Qt.callLater(card.focusField); } }
                NumberAnimation on opacity { from: 0; to: 1; duration: 240 }
            }
        }
    }
}
