pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking
import qs
import qs.parts
import qs.services

// Networks nearby. Click one to join it. The dots on the right open what else can be done.
Column {
    id: root
    width: parent?.width ?? Theme.panel
    spacing: 6

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var found: [...wifi?.networks.values ?? []].filter(n => n.name).sort((a, b) => b.connected - a.connected || b.known - a.known || bars(b) - bars(a) || a.name.localeCompare(b.name))
    property var networks: []
    property var asking: null      // the one whose password is being typed
    property var wider: null       // the one that is folded out
    property string shown: ""      // a password you asked to see
    property var code: []          // the same to scan
    property var failed: null

    onFoundChanged: refresh()
    onAskingChanged: refresh()
    Component.onCompleted: refresh()
    Binding { target: root.wifi; property: "scannerEnabled"; value: true; when: root.wifi !== null && Networking.wifiEnabled }

    function bars(n: var): int { return Math.ceil(n.signalStrength * 4); }
    // Signals change all the time. The rows stay put while a password is typed.
    function refresh(): void {
        if (asking && found.includes(asking)) return;
        asking = null;
        if (found.length !== networks.length || found.some((n, i) => n !== networks[i])) networks = found;
    }
    function profile(n: var): var { return Net.connections.find(c => c.type === "802-11-wireless" && c.name === n.name) ?? null; }
    function choose(n: var): void {
        failed = null;
        if (n.connected) n.disconnect();
        else if (n.known || n.security === WifiSecurityType.Open) n.connect();
        else asking = asking === n ? null : n;
    }
    function widen(n: var): void { shown = ""; code = []; wider = wider === n ? null : n; }

    Entry {
        icon: Networking.wifiEnabled ? Icons.wifi : Icons.wifiOff
        name: "Wi-Fi"
        note: !root.wifi ? "No adapter" : !Networking.wifiEnabled ? "Off" : Net.wifi?.on ? Net.wifi.connection : "Not connected"
        onTapped: if (root.wifi) Networking.wifiEnabled = !Networking.wifiEnabled
        side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Networking.wifiEnabled; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled }
    }

    ListView {
        id: list
        width: parent.width
        height: Networking.wifiEnabled ? Math.min(root.code.length ? 560 : 334, contentHeight) : 0
        visible: height > 0
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: root.networks }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 } }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 160 } }
        move: Transition { NumberAnimation { property: "y"; duration: 300; easing.type: Easing.OutCubic } }
        displaced: Transition { NumberAnimation { property: "y"; duration: 300; easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: 120 } }

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool typing: root.asking === modelData
            readonly property bool wide: root.wider === modelData && !typing
            readonly property var mine: root.profile(modelData)
            readonly property bool locked: modelData.security !== WifiSecurityType.Open
            width: list.width
            height: 46 + (typing ? 48 : wide ? extra.height + 12 : 0)
            radius: Theme.r(16)
            clip: true
            color: modelData.connected ? Theme.raised : hover.hovered || typing || wide ? Theme.card : "transparent"
            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Connections { target: row.modelData; function onConnectionFailed(): void { root.failed = row.modelData; if (row.locked) root.asking = row.modelData; } }

            Item {
                width: parent.width
                height: 46
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.choose(row.modelData) }
                TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.widen(row.modelData) }
                DotBar { x: 16; anchors.verticalCenter: parent.verticalCenter; columns: 4; rows: 3; pitch: 5; dot: 3; value: root.bars(row.modelData) / 4 }
                Label { x: 50; width: parent.width - x - state.width - 62; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; strong: row.modelData.connected }
                Swap { id: state; anchors { right: menu.left; rightMargin: 6; verticalCenter: parent.verticalCenter } size: 12; color: root.failed === row.modelData ? Theme.alert : Theme.soft
                    words: root.failed === row.modelData ? "Failed" : row.modelData.stateChanging ? "Connecting" : row.modelData.connected ? hover.hovered ? "Disconnect" : "Connected" : row.modelData.known ? "Saved" : "" }
                Item {
                    id: menu
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    width: 34
                    height: 34
                    Rectangle { anchors.fill: parent; radius: Theme.r(17); color: over.hovered ? Qt.alpha(Theme.ink, 0.12) : "transparent" }
                    Icon { anchors.centerIn: parent; path: row.mine ? Icons.dots : row.locked ? Icons.lock : ""; line: row.mine ? 2.6 : 1.6; size: row.mine ? 18 : 15; color: Theme.soft }
                    HoverHandler { id: over; enabled: row.mine !== null; cursorShape: Qt.PointingHandCursor }
                    TapHandler { enabled: row.mine !== null; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.widen(row.modelData) }
                }
            }
            Secret {
                x: 8
                y: 44
                width: parent.width - 16
                visible: row.typing
                hint: root.failed === row.modelData ? "Incorrect password" : "Password"
                onVisibleChanged: if (visible) focusIt()
                onAccepted: text => { root.failed = null; row.modelData.connectWithPsk(text); root.asking = null; }
            }
            Flow {
                id: extra
                x: 14
                y: 46
                width: parent.width - 28
                spacing: 6
                visible: row.wide
                Repeater {
                    model: !row.mine ? [] : [
                        { text: "Connect automatically", on: row.mine.auto, run: () => Net.setAuto(row.mine, !row.mine.auto) },
                        ...(row.locked ? [{ text: root.shown ? "Copy password" : "Show password", run: () => { if (root.shown) { Quickshell.clipboardText = root.shown; Ui.show({ kind: "words", icon: Icons.lock, text: "Password copied" }, 1600); } else Net.reveal(row.mine, text => root.shown = text || "Not saved"); } }] : []),
                        { text: "Share", on: root.code.length > 0, run: () => { if (root.code.length) root.code = []; else Net.share(row.mine, rows => root.code = rows); } },
                        { text: "Forget", bad: true, run: () => { root.wider = null; Net.forget(row.mine); } }
                    ]
                    Pick { required property var modelData; text: modelData.text; on: modelData.on ?? false; bad: modelData.bad ?? false; onTapped: modelData.run() }
                }
                Label { visible: !!Net.problem[row.mine?.id]; width: parent.width; topPadding: 4; text: Net.problem[row.mine?.id] ?? ""; size: 13; color: Theme.alert }
                // Always black on white, because cameras expect that.
                Item {
                    visible: root.code.length > 0
                    width: parent.width
                    height: 268
                    Rectangle {
                        id: paper
                        readonly property int one: Math.floor(248 / Math.max(1, root.code.length))
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 6
                        width: 260
                        height: 260
                        radius: Theme.r(16)
                        color: "white"
                        Column {
                            anchors.centerIn: parent
                            Repeater {
                                model: root.code
                                Item {
                                    id: line
                                    required property string modelData
                                    width: paper.one * modelData.length / 2
                                    height: paper.one
                                    // Squares next to each other are one piece.
                                    Repeater { model: { const out = [], run = /#+/g; let m; while ((m = run.exec(line.modelData))) out.push([m.index / 2, m[0].length / 2]); return out; } Rectangle { required property var modelData; x: modelData[0] * paper.one; width: modelData[1] * paper.one; height: paper.one; color: "black" } }
                                }
                            }
                        }
                    }
                }
                Label { visible: root.shown !== ""; width: parent.width; topPadding: 4; bottomPadding: 4; text: root.shown; strong: true }
            }
        }
    }
    Label { x: 18; visible: Networking.wifiEnabled && !root.networks.length; text: "Searching"; color: Theme.soft; height: 34; verticalAlignment: Text.AlignVCenter }

    Entry {
        id: hidden
        visible: Networking.wifiEnabled && root.wifi !== null
        icon: Icons.plus
        name: "Hidden network"
        note: Net.busy.hidden ? "Connecting" : Net.problem.hidden ?? ""
        bad: !!Net.problem.hidden
        onTapped: { open = !open; if (open) title.input.forceActiveFocus(); }
        Column {
            width: parent.width
            spacing: 6
            Field { id: title; width: parent.width; hint: "Network name"; onAccepted: key.focusIt() }
            Secret { id: key; width: parent.width; hint: "Password"; onAccepted: text => { Net.joinHidden(title.text.trim(), text); title.text = ""; hidden.open = false; } }
        }
    }
}
