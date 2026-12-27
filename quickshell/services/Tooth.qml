pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs

// Brings your Bluetooth devices back when Bluetooth is turned on again, and says when one connects. Bluetooth lets go
// of them a moment before it reports that it is off, so what was connected is only written down once that lasts.
Singleton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var joined: on ? Bluetooth.devices.values.filter(d => d.connected) : []
    property var before: []           // addresses
    function start(): void {}

    onJoinedChanged: if (on) settle.restart()
    Timer { id: settle; interval: 1500; onTriggered: if (root.on) root.before = root.joined.map(d => d.address) }
    onOnChanged: { settle.stop(); if (on) again.restart(); }
    // The radio needs a moment after it is switched on.
    Timer { id: again; interval: 1500; onTriggered: Bluetooth.devices.values.filter(d => root.before.includes(d.address) && d.paired && !d.connected).forEach(d => d.connect()) }

    function icon(d: var): string { return /audio|head/.test(d.icon) ? Icons.headphones : /phone/.test(d.icon) ? Icons.phone : /keyboard/.test(d.icon) ? Icons.keyboard : Icons.bluetooth; }
    Instantiator {
        model: Bluetooth.devices
        QtObject {
            id: one
            required property var modelData
            readonly property bool here: modelData.connected
            onHereChanged: if (here && Ui.settled) said.restart()
            property Timer said: Timer { interval: 900; onTriggered: if (one.here) Ui.show({ kind: "words", icon: root.icon(one.modelData), text: one.modelData.name + " connected" + (one.modelData.batteryAvailable ? ", " + Math.round(one.modelData.battery * 100) + "%" : "") }, 2600) }
        }
    }
}
