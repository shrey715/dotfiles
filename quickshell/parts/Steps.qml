import QtQuick

// A wheel or two fingers that change something step by step: `Steps { onStepped: by => … }`, up is more. A touchpad sends many
// small movements where a wheel sends one, so they are added up. Qt calls both a touchpad on Wayland, and a WheelHandler only
// listens to a mouse unless it is told.
WheelHandler {
    id: root
    signal stepped(by: int)
    property real turned: 0
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    target: null
    onWheel: event => {
        // Up is up, also where the setting for natural scrolling turns pages the other way round.
        const by = (event.inverted ? -1 : 1) * event.angleDelta.y;
        // 120 is a notch, and Qt counts 12 for each pixel the fingers go.
        turned += by / (event.phase === Qt.NoScrollPhase ? 120 : 360);
        const whole = Math.trunc(turned);
        if (!whole) return;
        turned -= whole;
        stepped(whole);
    }
    onActiveChanged: if (!active) turned = 0
}
