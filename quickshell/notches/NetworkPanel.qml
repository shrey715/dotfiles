pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking
import qs
import qs.parts
import qs.services

// Wi-Fi, cable, VPN and the rest, each on a tab. On top: what you are connected with, and how fast.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    property int tab: Ui.tab

    Component.onCompleted: { Net.watched = true; Net.refresh(); }
    Component.onDestruction: Net.watched = false

    Rectangle {
        width: parent.width
        height: 96
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Icon { x: 18; y: 17; size: 20; path: Net.cable ? Icons.cable : Net.main ? Icons.wifi : Icons.wifiOff }
        Column {
            x: 50
            y: 12
            width: 170
            Swap { width: parent.width; words: Net.main?.connection || "Not connected"; strong: true; size: 15 }
            Swap { width: parent.width; words: Net.vpnOn ? "via " + Net.vpnName : Net.main?.ip ?? ""; size: 12; color: Net.vpnOn ? Theme.ink : Theme.soft }
        }
        Column {
            visible: Net.main !== null
            anchors { right: parent.right; rightMargin: 18 }
            y: 13
            Label { anchors.right: parent.right; text: "↓ " + Net.rate(Net.downRate); size: 13; strong: true }
            Label { anchors.right: parent.right; text: "↑ " + Net.rate(Net.upRate); size: 12; color: Theme.soft }
        }
        // The last 48 seconds, in dots
        Row {
            x: 18
            y: 66
            readonly property real most: Math.max(20000, ...Net.history)
            Repeater {
                model: 48
                Item {
                    id: line
                    required property int index
                    readonly property int tall: Math.ceil((Net.history[index - 48 + Net.history.length] ?? 0) / parent.most * 3)
                    width: 7
                    height: 18
                    Repeater { model: 3; Rectangle { required property int index; y: index * 6; width: 4; height: 4; radius: 2; color: 3 - index <= line.tall ? line.index === 47 ? Theme.second : Theme.ink : Qt.alpha(Theme.ink, 0.13) } }
                }
            }
        }
    }
    Entry { visible: Net.portal; icon: Icons.globe; name: "Sign in to this network"; note: Net.main?.connection ?? ""; onTapped: { Ui.close(); Net.signIn(); } }

    Tabs {
        width: parent.width
        names: ["Wi-Fi", "Wired", "VPN", "More"]
        marks: [false, Net.cable !== null, Net.vpnOn, Net.hotspot !== null || Net.airplane]
        current: root.tab
        onPicked: index => { body.ahead = index > root.tab; Ui.tab = index; }
    }

    Item {
        id: body
        property bool ahead: true
        width: parent.width
        height: view.item?.height ?? 0
        Behavior on height { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Loader {
            id: view
            width: parent.width
            sourceComponent: [wifi, wired, vpn, more][root.tab]
            onLoaded: arrive.restart()
            ParallelAnimation {
                id: arrive
                NumberAnimation { target: view; property: "x"; from: body.ahead ? 36 : -36; to: 0; duration: 280; easing.type: Easing.OutCubic }
                NumberAnimation { target: view; property: "opacity"; from: 0; to: 1; duration: 240 }
            }
        }
    }

    Component { id: wifi; WifiTab {} }

    // ---- cables

    Component {
        id: wired
        Column {
            width: root.width
            spacing: 6
            Repeater {
                model: Net.wired
                Entry {
                    required property var modelData
                    icon: Icons.cable
                    name: modelData.connection || modelData.name
                    note: modelData.on ? [modelData.speed, modelData.ip].filter(Boolean).join("  ·  ") : modelData.cable ? "Not connected" : "Unplugged"
                    on: modelData.on
                }
            }
            Label { visible: !Net.wired.length; x: 18; height: 44; verticalAlignment: Text.AlignVCenter; text: "No wired adapter"; color: Theme.soft }
            Label { visible: Net.wiredProfiles.length > 0; x: 18; topPadding: 6; text: "Saved"; size: 12; color: Theme.soft }
            Repeater {
                model: ScriptModel { values: Net.wiredProfiles; objectProp: "id" }
                Entry {
                    id: cable
                    required property var modelData
                    icon: Icons.cable
                    name: modelData.name
                    note: Net.busy[modelData.id] ? "Connecting" : Net.problem[modelData.id] || (modelData.on ? "Connected" : modelData.auto ? "Automatic" : "")
                    bad: !!Net.problem[modelData.id]
                    onTapped: open = !open
                    side: Switch { anchors.verticalCenter: parent.verticalCenter; on: cable.modelData.on; busy: !!Net.busy[cable.modelData.id]; onToggled: Net.toggle(cable.modelData) }
                    Row {
                        spacing: 6
                        Pick { text: "Connect automatically"; on: cable.modelData.auto; onTapped: Net.setAuto(cable.modelData, !cable.modelData.auto) }
                        Pick { text: "Forget"; bad: true; onTapped: Net.forget(cable.modelData) }
                    }
                }
            }
        }
    }

    // ---- VPN

    Component {
        id: vpn
        Column {
            width: root.width
            spacing: 6
            Repeater {
                model: ScriptModel { values: Net.vpns; objectProp: "id" }
                Entry {
                    id: tunnel
                    required property var modelData
                    readonly property bool asked: Net.asking === modelData.id
                    icon: Icons.shield
                    name: modelData.name
                    note: Net.busy[modelData.id] === "up" ? "Connecting" : Net.busy[modelData.id] ? "Disconnecting" : Net.problem[modelData.id] || (modelData.on ? "Connected" : asked ? "Password required" : "Off")
                    bad: !!Net.problem[modelData.id] && !Net.busy[modelData.id]
                    open: asked || wide
                    property bool wide: false
                    onAskedChanged: if (asked) Qt.callLater(key.focusIt)
                    onTapped: wide = !wide
                    side: Switch { anchors.verticalCenter: parent.verticalCenter; on: tunnel.modelData.on; busy: !!Net.busy[tunnel.modelData.id]; onToggled: Net.toggle(tunnel.modelData) }
                    Column {
                        width: parent.width
                        spacing: 6
                        Secret { id: key; width: parent.width; visible: tunnel.asked; hint: "VPN password"; onAccepted: text => Net.up(tunnel.modelData, text) }
                        Row {
                            visible: tunnel.wide
                            spacing: 6
                            Pick { text: "Change password"; onTapped: Net.asking = tunnel.modelData.id }
                            Pick { property bool sure: false; text: sure ? "Confirm" : "Forget"; bad: true; onTapped: if (sure) Net.forget(tunnel.modelData); else sure = true }
                        }
                    }
                }
            }
            Entry {
                visible: Net.warpThere
                icon: Icons.shield
                name: "Cloudflare WARP"
                note: Net.problem.warp || (Net.warp === "Connected" ? "Connected" : Net.warp === "Connecting" || Net.busy.warp ? "Connecting" : "Off")
                bad: !!Net.problem.warp
                side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Net.warp === "Connected"; busy: !!Net.busy.warp || Net.warp === "Connecting"; onToggled: Net.toggleWarp() }
                onTapped: Net.toggleWarp()
            }
            Entry { icon: Icons.plus; name: "Import VPN"; onTapped: Net.importVpn() }
        }
    }

    // ---- the rest

    Component {
        id: more
        Column {
            width: root.width
            spacing: 6
            Entry { icon: Icons.plane; name: "Airplane mode"; note: ""; onTapped: Net.setAirplane(!Net.airplane); side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Net.airplane; onToggled: Net.setAirplane(!Net.airplane) } }
            Entry {
                id: beam
                property string word: ""
                icon: Icons.beam
                name: "Hotspot"
                note: Net.busy.hotspot ? "Starting" : Net.problem.hotspot || (Net.hotspot ? Quickshell.env("USER") + "-laptop" + (word ? "  ·  " + word : "") : "Disconnects Wi-Fi")
                bad: !!Net.problem.hotspot
                onTapped: if (Net.hotspot) Net.reveal(Net.hotspot, text => word = text); else Net.setHotspot(true)
                side: [
                    Pick { anchors.verticalCenter: parent.verticalCenter; visible: Net.hotspot !== null && !beam.word; text: "Password"; onTapped: Net.reveal(Net.hotspot, text => beam.word = text) },
                    Switch { anchors.verticalCenter: parent.verticalCenter; on: Net.hotspot !== null; busy: !!Net.busy.hotspot; onToggled: { beam.word = ""; Net.setHotspot(!Net.hotspot); } }
                ]
            }
            Repeater {
                model: ScriptModel { values: Net.phones; objectProp: "id" }
                Entry {
                    id: tether
                    required property var modelData
                    icon: Icons.phone
                    name: modelData.name.replace(/ Network$/, "")
                    note: Net.busy[modelData.id] ? "Connecting" : Net.problem[modelData.id] || (modelData.on ? "Connected" : "")
                    bad: !!Net.problem[modelData.id]
                    onTapped: Net.toggle(modelData)
                    side: Switch { anchors.verticalCenter: parent.verticalCenter; on: tether.modelData.on; busy: !!Net.busy[tether.modelData.id]; onToggled: Net.toggle(tether.modelData) }
                }
            }
            Rectangle {
                visible: Net.main !== null
                width: parent.width
                height: facts.height + 24
                radius: Theme.round
                color: Theme.card; border { width: Theme.hair; color: Theme.line }
                Column {
                    id: facts
                    x: 18
                    y: 12
                    width: parent.width - 36
                    spacing: 4
                    Repeater {
                        model: [["Address", Net.main?.ip], ["Router", Net.main?.gateway], ["DNS", Net.main?.dns], ["Hardware", Net.main?.address]].filter(row => row[1])
                        Item {
                            id: fact
                            required property var modelData
                            width: facts.width
                            height: 24
                            Label { anchors.verticalCenter: parent.verticalCenter; text: fact.modelData[0]; size: 13; color: Theme.soft }
                            Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fact.modelData[1]; size: 13; strong: over.hovered }
                            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: { Quickshell.clipboardText = fact.modelData[1]; Ui.show({ kind: "words", icon: Icons.even, text: "Copied" }, 1200); } }
                        }
                    }
                }
            }
            Entry { icon: Icons.list; name: "All connections"; onTapped: { Ui.close(); Launch.app(["kitty", "--title", "Connections", "nmtui"], "kitty", ""); } }
        }
    }
}
