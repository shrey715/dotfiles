import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs
import qs.lock
import qs.parts
import qs.services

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
                root.open = true;
                fly.start();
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
    property bool open: false
    // The time goes back to its place on the desktop, and then it is unlocked.
    Timer { id: fly; interval: Theme.t(300) + 20; onTriggered: { session.locked = false; leave.start(); } }
    // Hyprland has to hear about the unlock before this ends.
    Timer { id: leave; interval: 150; onTriggered: Qt.quit() }

    WlSessionLock {
        id: session
        locked: true

        WlSessionLockSurface {
            id: surface
            color: Theme.ground

            // On an empty desktop the time comes from its place there, while the wallpaper blurs, and goes back in the end.
            readonly property var place: Hyprland.monitorFor(surface.screen)?.activeWorkspace?.toplevels.values.length === 0 && Theme.moves("lock") ? Tiles.time(width, height, card.time.implicitWidth / 13) : null
            property real away: 1            // from the lock screen: 0 is here
            NumberAnimation on away { from: 1; to: 0; duration: Theme.t(420); easing.type: Easing.InOutCubic }
            NumberAnimation { running: root.open; target: surface; property: "away"; to: 1; duration: Theme.t(300); easing.type: Easing.InOutCubic }

            Image {
                id: picture
                anchors.fill: parent
                source: "file://" + Quickshell.env("HOME") + "/.config/desktop/wallpaper.jpg"
                onStatusChanged: if (status === Image.Error) source = "file://" + Quickshell.env("HOME") + "/.config/wallpaper.jpg"
                sourceSize: Qt.size(surface.width * Screen.devicePixelRatio, 0)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: surface.place !== null && surface.away > 0
            }
            // Blurred once, in small. That is all the graphics card has to keep.
            ShaderEffectSource {
                id: haze
                anchors.fill: parent
                sourceItem: blur
                live: false
                smooth: true
                opacity: surface.place ? 1 - surface.away : 1
                Item {
                    id: blur
                    width: 480
                    height: 270
                    visible: false
                    Image { id: small; anchors.fill: parent; source: picture.source; sourceSize: Qt.size(480, 270); fillMode: Image.PreserveAspectCrop; visible: false; onStatusChanged: if (status === Image.Ready) haze.scheduleUpdate() }
                    MultiEffect { anchors.fill: parent; source: small; blurEnabled: true; blur: 1; blurMax: 20; brightness: -0.1 }
                }
            }
            Dots {
                readonly property point here: {
                    const all = [card.time.x, card.time.y, card.time.parent.x, card.time.parent.y], p = card.time.mapToItem(card, card.time.width / 2, card.time.height / 2);   // `all` has it follow them
                    return Qt.point(card.x + card.width / 2 + (p.x - card.width / 2) * card.scale, card.y + card.height / 2 + (p.y - card.height / 2) * card.scale);
                }
                readonly property var place: surface.place ?? { x: here.x, y: here.y, pitch: 13 * card.scale }
                z: 1
                visible: surface.place !== null && surface.away > 0
                x: here.x + (place.x - here.x) * surface.away - width / 2
                y: here.y + (place.y - here.y) * surface.away - height / 2
                scale: card.scale + (place.pitch / 13 - card.scale) * surface.away
                text: card.time.text
                pitch: 13
                dot: 10
                unlit: 0.07
                colon: Theme.second
            }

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
                opacity: Math.max(0, 1 - surface.away * 1.6)
                time.opacity: surface.place && surface.away > 0 ? 0 : 1
            }
        }
    }
}
