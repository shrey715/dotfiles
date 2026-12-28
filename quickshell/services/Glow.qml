pragma Singleton

import QtQuick
import Quickshell
import qs

// What the dots around the middle notch tell (parts/Lights.qml): a call or an alarm, something urgent, the charge when
// the cable goes in or out, and how much is left of a timer.
Singleton {
    id: root
    readonly property bool ring: Prefs.now.glowCall && (Clocks.ringing.length > 0 || calling)
    readonly property var timer: Prefs.now.glowTimer ? [...Clocks.running].sort((a, b) => a.ends - b.ends)[0] ?? null : null
    readonly property string way: ring ? "ring" : pulse.running ? "alert" : fill.running ? "fill" : timer ? "left" : ""
    readonly property real value: way === "fill" ? Power.percent / 100 : part
    property real part: 0
    property bool calling: false
    function called(n: var): void { if (/^call/.test(n.hints?.category ?? "") || /kde ?connect/i.test(n.appName) && /call/i.test(n.summary) && !/missed/i.test(n.summary)) { calling = true; over.restart(); n.closed.connect(() => root.calling = false); } }
    function news(n: var, urgent: bool): void { called(n); if (Prefs.now.glowNotice || urgent && Prefs.now.glowCall) pulse.restart(); }
    Timer { id: over; interval: 40000; onTriggered: root.calling = false }
    Timer { id: pulse; interval: 1500 }
    Timer { id: fill; interval: 3600 }
    Connections { target: Power; enabled: Prefs.now.glowCharge; function onPluggedChanged(): void { if (Ui.settled && Power.present) fill.restart(); } }
    // Often enough that no dot is late
    Timer { interval: Math.max(1000, (root.timer?.total ?? 0) / 44); repeat: true; triggeredOnStart: true; running: root.timer !== null; onTriggered: root.part = Math.max(0, Math.min(1, (root.timer.ends - Date.now()) / root.timer.total)) }
}
