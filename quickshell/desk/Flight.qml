pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.parts
import qs.services
import "../parts/spring.js" as Spring

// Pictures of windows on their way (services/Flights.qml): into their icon in the dock, out of it, or to another size. Then
// the old picture turns into the new one, as KWin does it. The movement runs in the thread that draws, so it goes on
// smoothly while everything else here is busy with what changed.
PanelWindow {
    id: root
    required property string monitor
    readonly property var mine: Flights.list.filter(f => f.screen === monitor)
    visible: mine.length > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "flight"

    // A window with the title bar that Hyprland gives it, which isn't in the picture of an app
    component Shot: Item {
        id: shot
        property var window
        property real bar: 0
        property bool live: false
        readonly property alias view: picture
        Rectangle {
            visible: shot.bar > 0
            width: parent.width
            height: shot.bar
            color: Theme.ground
            Text { visible: Prefs.now.tbTitle; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 320); elide: Text.ElideRight; textFormat: Text.PlainText; text: shot.window?.title ?? ""; color: Theme.ink; font { family: Theme.font; pointSize: Prefs.now.tbSize * 0.75; weight: Font.DemiBold } }
            Row {
                readonly property real wide: Math.max(12, Math.floor(shot.bar * 0.53))
                readonly property bool fore: Prefs.now.tbSide === "left"
                x: fore ? 12 : parent.width - width - 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                layoutDirection: fore ? Qt.LeftToRight : Qt.RightToLeft
                Repeater { model: Prefs.now.tbButtons; Rectangle { required property string modelData; width: parent?.wide ?? 0; height: width; radius: width / 2; color: modelData === "close" ? Theme.second : Theme.raised } }
            }
        }
        ScreencopyView { id: picture; y: shot.bar; width: parent.width; height: parent.height - y; captureSource: shot.window?.wayland ?? null; live: shot.live; paintCursor: false }
    }

    Repeater {
        model: ScriptModel { values: root.mine; objectProp: "id" }
        Item {
            id: one
            required property var modelData
            readonly property string way: modelData.way
            readonly property real bar: modelData.bar
            readonly property real rim: Prefs.now.border
            anchors.fill: parent
            // The frame around it: the window, its bar and its border
            function frame(at: var): vector4d { return Qt.vector4d(at[0] - rim, at[1] - bar - rim, at[2] + 2 * rim, at[3] + bar + 2 * rim); }
            readonly property vector4d start: frame(modelData.at)
            readonly property vector4d dock: {
                const icon = Flights.docks[root.monitor]?.(modelData.window.wayland) ?? Qt.rect(root.width / 2 - 20, root.height, 40, 40), k = Math.min(icon.width / start.z, icon.height / start.w);
                return Qt.vector4d(icon.x + icon.width / 2 - start.z * k / 2, icon.y + icon.height / 2 - start.w * k / 2, start.z * k, start.w * k);
            }
            property var goal: null          // where one that changes its size goes

            Shot { id: old; window: one.modelData.window; bar: one.bar; width: one.modelData.at[2]; height: one.modelData.at[3] + one.bar }
            ShaderEffectSource { id: oldTex; sourceItem: old; hideSource: true; visible: false; mipmap: true; smooth: true }
            Loader {
                id: next
                active: one.goal !== null
                sourceComponent: Item {
                    readonly property alias tex: newTex
                    readonly property size has: now.view.sourceSize
                    readonly property bool ready: now.view.hasContent && Math.abs(has.width / has.height - one.goal[2] / one.goal[3]) < 0.03
                    onReadyChanged: if (ready) soon.start()
                    // A picture later, when it has been drawn into its texture
                    Timer { id: soon; interval: 16; onTriggered: turn.start() }
                    Shot { id: now; window: one.modelData.window; bar: one.bar; live: true; width: one.goal[2]; height: one.goal[3] + one.bar }
                    ShaderEffectSource { id: newTex; sourceItem: now; hideSource: true; visible: false; live: true }
                }
            }
            ShaderEffect {
                id: ship
                anchors.fill: parent
                property real part: one.way === "in" ? 1 : 0
                property real fresh: 0
                property real gone: one.way === "morph" ? 0 : 1
                property real rim: one.rim
                property real here: 0
                property vector2d round: { const r = Prefs.now.corner; return one.way === "morph" ? Qt.vector2d(r, r) : one.way === "out" ? Qt.vector2d(r, 4) : Qt.vector2d(r, 4); }
                property vector4d from: one.start
                property vector4d to: one.way === "morph" ? one.start : one.dock
                property color edge: Theme.ink
                property var before: oldTex
                property var after: next.item?.tex ?? oldTex
                vertexShader: Qt.resolvedUrl("../parts/flight.vert.qsb")
                fragmentShader: Qt.resolvedUrl("../parts/flight.frag.qsb")
            }
            UniformAnimator { id: move; target: ship; uniform: "part"; onFinished: one.arrived() }
            UniformAnimator { id: turn; target: ship; uniform: "fresh"; from: 0; to: 1; duration: Theme.t(170); easing.type: Easing.InOutQuad }

            property var trip: null
            function go(from: real, to: real, time: real): void {
                trip = { w: 2 * Math.PI / (time * Theme.pace), u: 0, bounce: 0, wait: 0, start: Date.now() };
                move.from = from;
                move.to = to;
                move.duration = Spring.length(trip);
                move.easing.type = Easing.BezierSpline;
                move.easing.bezierCurve = Spring.curve(trip);
                move.restart();
            }
            // Its picture is on the screen: now the window can go, or change.
            property int drawn: 0
            Connections {
                target: old.view.hasContent && one.drawn < 4 ? one.Window.window : null
                function onFrameSwapped(): void {
                    if (one.drawn++ === 0) ship.here = 1;
                    else if (one.drawn === 3) one.shown();
                }
            }
            function shown(): void {
                if (way === "in") return go(1, 0, 0.3);
                Flights.lua("ready", modelData.address);
                if (way === "morph") return;
                // Into the dock it gets faster, and is gone before it is small.
                move.from = 0; move.to = 1; move.duration = Theme.t(230); move.easing.type = Easing.BezierSpline; move.easing.bezierCurve = [0.35, 0.05, 0.75, 0.55, 1, 1];
                move.restart();
            }
            Connections {
                target: Flights
                enabled: one.way === "morph"
                function onMoved(address: string, at: var): void {
                    if (address !== one.modelData.address) return;
                    // One that is sent elsewhere on the way goes on from where it is.
                    if (one.trip) { const p = Spring.at(one.trip, Date.now() - one.trip.start)[0], a = ship.from, b = ship.to; ship.from = Qt.vector4d(a.x + (b.x - a.x) * p, a.y + (b.y - a.y) * p, a.z + (b.z - a.z) * p, a.w + (b.w - a.w) * p); }
                    one.goal = at;
                    ship.to = one.frame(at);
                    one.go(0, 1, 0.28);
                }
            }
            function arrived(): void {
                if (way === "out") return Flights.done(modelData.id);
                Flights.lua("landed", modelData.address);
                over.start();
            }
            Timer { id: over; interval: 50; onTriggered: Flights.done(one.modelData.id) }
            // Whatever happens, it doesn't stay.
            Timer { running: true; interval: 1500; onTriggered: { Flights.lua("landed", one.modelData.address); Flights.done(one.modelData.id); } }
        }
    }
}
