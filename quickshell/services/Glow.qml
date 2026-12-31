pragma Singleton

import QtQuick
import Quickshell
import qs

// What the dots around the middle notch tell (parts/Lights.qml): a call, something urgent, and the charge when the cable goes
// in or out.
Singleton {
    id: root
    readonly property bool ring: Prefs.now.glowCall && calling
    readonly property string way: ring ? "ring" : pulse.running ? "alert" : fill.running ? "fill" : ""
    readonly property real value: Power.percent / 100
    property bool calling: false
    function called(n: var): void { if (/^call/.test(n.hints?.category ?? "") || /kde ?connect/i.test(n.appName) && /call/i.test(n.summary) && !/missed/i.test(n.summary)) { calling = true; over.restart(); n.closed.connect(() => root.calling = false); } }
    function news(n: var, urgent: bool): void { called(n); if (Prefs.now.glowNotice || urgent && Prefs.now.glowCall) pulse.restart(); }
    Timer { id: over; interval: 40000; onTriggered: root.calling = false }
    Timer { id: pulse; interval: 1500 }
    Timer { id: fill; interval: 3600 }
    Connections { target: Power; enabled: Prefs.now.glowCharge; function onPluggedChanged(): void { if (Ui.settled && Power.present) fill.restart(); } }
}
