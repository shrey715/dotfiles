pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Polkit

// When something needs your password to go on, such as installing an app, polkit asks here. overview/Permit.qml
// shows it. The password goes straight to the system's own helper, which checks it.
Singleton {
    id: root
    readonly property var flow: agent.flow
    readonly property bool asking: agent.isActive && flow !== null
    readonly property bool ready: agent.isRegistered
    function start(): void {}
    function answer(text: string): void { if (flow?.isResponseRequired) flow.submit(text); }
    function refuse(): void { flow?.cancelAuthenticationRequest(); }
    PolkitAgent { id: agent }
}
