import QtQuick
import QtQuick.Templates as T
import Qt.labs.animation
import qs

// Free scrolling with the touchpad: `Free { view: list }` inside a Flickable. Qt lets a Flickable go on by itself only after a
// touchscreen, or where the system sends the movement on, and on Wayland it doesn't. So this follows the fingers, and hands the
// speed they were lifted with to the Flickable's own flick(). The mouse wheel stays with the Flickable.
WheelHandler {
    id: root
    required property Flickable view
    property bool turns: false          // a wheel goes along a list that lies sideways
    property real far: 0.45             // how far it goes on: so many seconds of the speed at the end
    readonly property bool along: view.flickableDirection === Flickable.HorizontalFlick || (view as ListView)?.orientation === ListView.Horizontal
    readonly property bool busy: live || view.moving

    parent: view
    target: null
    orientation: along ? Qt.Horizontal : Qt.Vertical
    // On Wayland Qt says every wheel is a touchpad, and a handler takes an event before onWheel can say no. So this is only on
    // while fingers are down. `begin` notices those: a handler isn't told, and an area alone loses them to the Flickable.
    enabled: fingers && view.enabled && high - low >= 1
    acceptedDevices: PointerDevice.TouchPad
    acceptedModifiers: Qt.NoModifier
    blocking: !passed
    property bool fingers: false
    readonly property MouseArea begin: MouseArea {
        parent: root.view
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.NoButton
        onWheel: event => {
            event.accepted = false;
            // The last end may have gone to something that slid under the pointer.
            if (event.phase === Qt.ScrollBegin) { root.live = root.passed = root.fingers = false; root.fingers = true; }
            else if (event.phase !== Qt.ScrollUpdate) root.fingers = false;
            if (root.turns && event.phase === Qt.NoScrollPhase && event.angleDelta.y) { root.view.flick(event.angleDelta.y * 8, 0); event.accepted = true; }
        }
    }
    // What Tab or an arrow goes to comes into sight.
    readonly property Item keyed: view.Window.activeFocusItem
    onKeyedChanged: {
        if (!(keyed as T.Control)?.visualFocus) return;
        for (let i = keyed.parent; i; i = i.parent) if (i === view.contentItem) return view.positionViewAtChild(keyed, Flickable.Contain, Qt.point(0, 0));
    }
    // Lists are not dragged with a mouse, only on a touchscreen.
    Component.onCompleted: view.acceptedButtons = Qt.NoButton

    readonly property real low: along ? view.originX - view.leftMargin : view.originY - view.topMargin
    readonly property real high: Math.max(low, along ? view.originX + view.contentWidth + view.rightMargin - view.width : view.originY + view.contentHeight + view.bottomMargin - view.height)

    property bool live: false           // the fingers move this view
    property bool passed: false         // they go the other way, which is for the view around it
    property real carry: 0              // the speed it still had when they came back
    property real raw: 0
    property real at: 0                 // `raw`, with less and less give past the ends
    readonly property Toss toss: Toss {}
    readonly property real give: (along ? view.width : view.height) * 0.4
    BoundaryRule on at { minimum: root.low; maximum: root.high; minimumOvershoot: root.give; maximumOvershoot: root.give }
    readonly property Binding rest: Binding { target: root.view; property: "interactive"; value: false; when: root.passed }

    onWheel: event => {
        const by = along ? event.pixelDelta.x : event.pixelDelta.y, cross = along ? event.pixelDelta.y : event.pixelDelta.x;
        if (!live && !passed && (by || cross)) {
            if (Math.abs(cross) > Math.abs(by)) { passed = true; return; }
            carry = view.flicking ? (along ? view.horizontalVelocity : view.verticalVelocity) : 0;
            live = true;
            view.cancelFlick();
            raw = along ? view.contentX : view.contentY;
            toss.start();
            toss.at(raw, 0);
        }
        if (!live || !by) return;
        raw = Math.max(low - give, Math.min(high + give, raw - by));
        toss.at(raw, 0);
        at = raw;
        if (along) view.contentX = at; else view.contentY = at;
    }
    onActiveChanged: {
        if (active) return;
        const mine = live;
        live = passed = fingers = false;
        // An end comes for each direction, and the second one goes to the Flickable, which then stops what it does. So after that.
        if (mine) { toss.stop(); Qt.callLater(go); }
    }
    function go(): void {
        if (live) return;
        const now = along ? view.contentX : view.contentY;
        let speed = toss.x;
        if (now < low || now > high || Math.abs(speed) < 60 || !Theme.pace) return view.returnToBounds();
        if (carry * speed > 0) speed += carry * 0.6;        // one swipe after the other gets faster
        speed = Math.max(-9000, Math.min(9000, speed));
        view.maximumFlickVelocity = 9000;
        view.flickDeceleration = Math.abs(speed) / (2 * far);
        view.flick(along ? -speed : 0, along ? 0 : -speed);
    }
}
