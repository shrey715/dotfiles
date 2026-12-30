pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import qs
import qs.parts
import qs.services
import qs.widgets

// One piece of the top bar, such as the clock or the battery. Prefs.sides says which are in which notch. Each opens
// what it stands for, and hides while there is nothing to show.
Loader {
    id: root
    property string kind
    property string monitor
    property bool sits: true                 // the notch shows its pieces, and not a panel
    readonly property string open: Ui.screen === monitor ? Ui.open : ""
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var pieces: ({
        workspaces: spaces, title: named, music: bars, date: day, clock: time, notices: news, weather: sky, processor: busy, record: film,
        tray: aTray, shelf: aShelf, awake: anEye, drives: aDrive, phone: aPhone, bluetooth: aTooth, vpn: aShield, network: aNetwork, layout: aLayout, brightness: aSun, sound: aSpeaker, battery: aBattery, timer: aTimer, power: aPower, privacy: dots
    })
    height: Theme.bar
    visible: item?.wanted ?? true
    sourceComponent: pieces[kind] ?? null

    // A second click on the same icon closes it. Another one goes to its page.
    function show(page: string, tab: int): void {
        if (root.open === "control" && Ui.page === page && (page !== "network" || Ui.tab === tab)) return Ui.close();
        Ui.tab = tab;
        Ui.visit(page, root.monitor);
    }
    component Lamp: Item {
        id: lamp
        property string page
        property int tab: 0
        property alias path: sign.path
        property real size: 18
        property bool faint: false
        property bool wanted: true
        property alias tip: hint.text
        property var opens: () => root.show(lamp.page, lamp.tab)
        Tip { id: hint }
        width: size + 10
        height: Theme.bar
        Rectangle { anchors.centerIn: parent; width: 30; height: 28; radius: Theme.knob(28); color: over.hovered || root.open === "control" && Ui.page === lamp.page && (lamp.page !== "network" || Ui.tab === lamp.tab) ? Theme.raised : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }
        Icon { id: sign; anchors.centerIn: parent; size: lamp.size; color: lamp.faint ? Theme.soft : Theme.ink }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: lamp.opens() }
    }
    // What uses the camera, the microphone, the screen or your location: a dot in a color of its own, which tells more when it
    // comes and under the pointer. A click goes to the app, a right click on the microphone mutes it.
    Component {
        id: dots
        Item {
            readonly property bool wanted: Uses.list.length > 0
            width: all.width + 8
            height: Theme.bar
            Row {
                id: all
                x: 4
                height: Theme.bar
                spacing: 5
                Repeater {
                    model: ScriptModel { values: Uses.list; objectProp: "kind" }
                    Rectangle {
                        id: use
                        required property var modelData
                        readonly property string who: modelData.apps.map(a => a.name).filter(Boolean).join(", ") || modelData.name
                        readonly property bool wide: fresh.running || over.hovered
                        anchors.verticalCenter: parent?.verticalCenter
                        width: wide ? 28 + Math.min(150, called.implicitWidth) + 10 : 9
                        height: wide ? 24 : 9
                        radius: height / 2
                        color: modelData.color
                        clip: true
                        Glide on width {}
                        Glide on height {}
                        Timer { id: fresh; interval: 3200; running: true }
                        onWhoChanged: fresh.restart()
                        Item {
                            anchors.fill: parent
                            opacity: use.wide ? 1 : 0
                            Fade on opacity {}
                            Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 15; path: use.modelData.kind === "mic" && Audio.micMuted ? Icons.micOff : use.modelData.icon; color: "#101010" }
                            Label { id: called; x: 28; width: Math.min(150, implicitWidth); anchors.verticalCenter: parent.verticalCenter; text: use.who; size: 12; strong: true; color: "#101010" }
                        }
                        HoverHandler { id: over; margin: 8; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            margin: 8
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            gesturePolicy: TapHandler.ReleaseWithinBounds
                            onTapped: (point, button) => {
                                if (button === Qt.RightButton && use.modelData.kind === "mic") { if (Audio.source) Audio.source.muted = !Audio.source.muted; return; }
                                const entries = use.modelData.apps.map(a => a.entry).filter(Boolean), window = ToplevelManager.toplevels.values.find(w => entries.includes(Apps.owner(w)));
                                if (window) Tasks.show(window); else if (use.modelData.kind === "mic") root.show("sound", 0);
                            }
                        }
                    }
                }
            }
        }
    }
    // What opens the notifications and the calendar
    component Hall: MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onPressed: mouse => { if (mouse.button === Qt.RightButton) Ui.toggle("clockMenu", root.monitor); } onClicked: mouse => { if (mouse.button === Qt.LeftButton) Ui.toggle("hub", root.monitor); } }

    Component {
        id: spaces
        Item {
            width: track.width
            height: Theme.bar
            // Between the numbers and with a right click it opens all of them.
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onClicked: Ui.toggle("overview", root.monitor) }
            WorkspaceTrack { id: track; monitor: root.monitor }
        }
    }
    Component {
        id: named
        Item {
            readonly property var window: ToplevelManager.activeToplevel
            readonly property bool wanted: app.text !== ""
            Tip { text: parent.window?.title ?? "" }
            width: app.width + 16
            height: Theme.bar
            Rectangle { y: 4; width: parent.width; height: Theme.bar - 8; radius: Theme.knob(28); color: over.containsMouse || root.open === "window" ? Theme.raised : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }
            Swap { id: app; x: 8; height: Theme.bar; width: Math.min(implicitWidth, 200); verticalAlignment: Text.AlignVCenter; size: 13; color: over.containsMouse ? Theme.ink : Theme.soft; words: parent.window?.activated ? Apps.entry(parent.window.appId)?.name || parent.window.appId : "" }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor; onClicked: Ui.toggle("window", root.monitor) }
        }
    }
    Component {
        id: bars
        Item {
            readonly property bool wanted: Media.playing || Media.fresh
            width: keys.x + keys.width
            height: Theme.bar
            Spectre { id: wave; x: 4; anchors.verticalCenter: parent.verticalCenter; watching: Media.playing && root.sits; columns: 10; rows: 6; pitch: 3; dot: 2; unlit: 0.12 }
            // The whole name
            Item { width: keys.x; height: parent.height; Tip { text: [Media.title, Media.player?.trackArtist].filter(Boolean).join(" · ") } }
            // It keeps its width while the pointer is on the buttons, so they stay where they are from song to song.
            Binding { target: called; property: "width"; value: called.implicitWidth; when: !Media.held; restoreMode: Binding.RestoreNone }
            Slide { id: called; x: wave.x + 40; anchors.verticalCenter: parent.verticalCenter; words: Media.title; color: Media.playing ? Theme.ink : Theme.soft; moving: Media.playing && root.sits; led: Spectrum.bars.length > 0 }
            Connections { target: Spectrum; function onBarsChanged(): void { called.step(); } }
            Hall {}
            component Key: MouseArea {
                id: key
                property alias path: sign.path
                property alias tip: hint.text
                Tip { id: hint }
                width: 26
                height: Theme.bar
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: Theme.knob(26); color: key.containsMouse && key.enabled ? Theme.raised : "transparent"; scale: key.pressed ? 0.9 : 1; Behavior on color { ColorAnimation { duration: Theme.fast } } Glide on scale { time: 0.14 } }
                Icon { id: sign; anchors.centerIn: parent; size: 14; filled: true; color: Theme.ink; opacity: key.enabled ? 1 : 0.35 }
            }
            Row {
                id: keys
                x: called.x + (called.width ? called.width + 8 : -4)
                Key { tip: "Previous"; path: Icons.previous; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
                Key { tip: Media.playing ? "Pause" : "Play"; path: Media.playing ? Icons.pause : Icons.play; enabled: Media.player?.canTogglePlaying ?? false; onClicked: Media.player.togglePlaying() }
                Key { tip: "Next"; path: Icons.next; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
                HoverHandler { onHoveredChanged: Media.held = hovered }
                Component.onDestruction: Media.held = false
            }
        }
    }
    Component { id: day; Item { width: words.implicitWidth + 8; height: Theme.bar; SystemClock { id: date; precision: SystemClock.Minutes } Tip { text: Qt.formatDateTime(date.date, "dddd, d MMMM yyyy") } Label { id: words; x: 4; height: Theme.bar; verticalAlignment: Text.AlignVCenter; text: Qt.formatDateTime(date.date, Prefs.now.barDate || "ddd d"); size: 15; color: Theme.soft } Hall {} } }
    Component {
        id: time
        Item {
            width: digits.width + 8
            height: Theme.bar
            SystemClock { id: clock; precision: Prefs.now.barSeconds ? SystemClock.Seconds : SystemClock.Minutes }
            Dots { id: digits; rolls: true; x: 4; anchors.verticalCenter: parent.verticalCenter; text: Prefs.clock(clock.date) + (Prefs.now.barSeconds ? ":" + Qt.formatDateTime(clock.date, "ss") : ""); pitch: 2; dot: 1.5; unlit: 0; colon: Theme.second }
            Hall {}
        }
    }
    Component { id: news; Item { readonly property bool wanted: Notifs.list.length > 0; Tip { text: Notifs.list.length + (Notifs.list.length === 1 ? " notification" : " notifications") } width: 16; height: Theme.bar; Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Notifs.quiet ? Theme.soft : Theme.second } Hall {} } }
    Component {
        id: sky
        Item {
            readonly property bool wanted: Weather.now !== null
            Tip { text: [Weather.now?.word, Weather.place?.name].filter(Boolean).join(" · ") }
            width: warm.x + warm.width + 10
            height: Theme.bar
            Icon { x: 5; anchors.verticalCenter: parent.verticalCenter; path: Weather.now?.icon ?? Icons.cloud; size: 17 }
            Dots { id: warm; x: 28; anchors.verticalCenter: parent.verticalCenter; text: String(Weather.now?.warm ?? 0); pitch: 2; dot: 1.5; unlit: 0 }
            Rectangle { x: warm.x + warm.width + 2; y: Theme.bar / 2 - 7; width: 4; height: 4; radius: 2; color: "transparent"; border { width: 1; color: Theme.ink } }
            Hall {}
        }
    }
    Component {
        id: busy
        Item {
            width: 54
            height: Theme.bar
            Tip { text: "Processor " + Math.round(Machine.processor * 100) + "%" }
            Component.onCompleted: Machine.watchers++
            Component.onDestruction: Machine.watchers--
            Icon { x: 5; anchors.verticalCenter: parent.verticalCenter; path: Icons.pulse; size: 16 }
            Dots { x: 27; anchors.verticalCenter: parent.verticalCenter; text: String(Math.round(Machine.processor * 100)); pitch: 2; dot: 1.5; unlit: 0 }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { Ui.close(); Load.shown = !Load.shown; } }
        }
    }
    // Starts a video of the screen, and shows how long it is while it is made.
    Component {
        id: film
        Item {
            width: Record.on ? going.width + 10 : 28
            Tip { text: Record.on ? "Stop recording" : "Record screen" }
            height: Theme.bar
            Rectangle { anchors.centerIn: parent; width: parent.width; height: 28; radius: Theme.knob(28); color: over.containsMouse ? Theme.raised : "transparent" }
            Icon { visible: !Record.on; anchors.centerIn: parent; path: Icons.film; size: 17 }
            Row {
                id: going
                visible: Record.on
                anchors.centerIn: parent
                spacing: 7
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: over.containsMouse ? 2 : 4.5; color: Theme.second }
                Dots { anchors.verticalCenter: parent.verticalCenter; text: Record.time; pitch: 2; dot: 1.5; unlit: 0; color: Theme.second }
            }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shot.film() }
        }
    }
    Component {
        id: aTray
        TrayDrawer {
            readonly property bool wanted: SystemTray.items.values.length > 0
            height: Theme.bar
            onMenuRequested: item => { const same = root.open === "tray" && Ui.tray === item; Ui.close(); if (!same) { Ui.tray = item; Ui.toggle("tray", root.monitor); } }
        }
    }
    Component {
        id: aShelf
        Lamp {
            tip: "File shelf · " + (Shelf.files.length === 1 ? "1 file" : Shelf.files.length + " files")
            wanted: Shelf.files.length > 0
            path: Icons.folder
            size: 17
            opens: () => Ui.toggle("shelf", root.monitor)
        }
    }
    Component { id: anEye; Lamp { page: "battery"; tip: ["Keep awake", Awake.words].filter(Boolean).join(" · "); wanted: Awake.on; path: Icons.eye } }
    Component { id: aDrive; Lamp { page: "drives"; tip: Drives.list.map(d => d.name).join(", "); wanted: Drives.list.length > 0; path: Icons.usb; size: 16 } }
    Component { id: aPhone; Lamp { page: "phone"; tip: [Phones.near.length > 1 ? "" : Phones.phone?.name, Phones.about].filter(Boolean).join(" · "); wanted: Phones.near.length > 0; path: Phones.icon(Phones.phone); size: 16 } }
    Component { id: aTooth; Lamp { page: "bluetooth"; tip: Bluetooth.devices.values.filter(d => d.connected).map(d => d.name + (d.batteryAvailable ? " " + Math.round(d.battery * 100) + "%" : "")).join(", "); wanted: Bluetooth.devices.values.some(d => d.connected); path: Icons.bluetooth; size: 16 } }
    Component { id: aShield; Lamp { page: "network"; tab: 2; tip: ["VPN", Net.vpnName].filter(Boolean).join(" · "); wanted: Net.vpnOn; path: Icons.shield; size: 16 } }
    Component { id: aNetwork; Lamp { page: "network"; tab: Net.cable ? 1 : 0; tip: Net.cable ? "Ethernet" : Net.airplane ? "Airplane mode" : root.wifi?.networks.values.find(n => n.connected)?.name || "Not connected"; path: Net.cable ? Icons.cable : Net.airplane ? Icons.plane : root.wifi?.connected ? Icons.wifi : Icons.wifiOff; faint: !Net.cable && !root.wifi?.connected } }
    Component { id: aSun; Lamp { page: "bright"; tip: "Brightness " + Math.round(Brightness.value * 100) + "%"; path: Icons.sun; WheelHandler { onWheel: event => Brightness.set(Math.max(0.01, Math.min(1, Brightness.value + Math.sign(event.angleDelta.y) * 0.05))) } } }
    Component { id: aSpeaker; Lamp { page: "sound"; tip: Audio.muted ? "Muted" : "Volume " + Math.round(Audio.volume * 100) + "%"; path: Audio.muted ? Icons.muted : Icons.sound; faint: Audio.muted } }
    Component {
        id: aLayout
        Item {
            readonly property bool wanted: Layouts.several
            Tip { text: Layouts.now || "Keyboard layout" }
            width: tag.width + 14
            height: Theme.bar
            Label { id: tag; anchors.centerIn: parent; text: Layouts.tag; size: 12; strong: true }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Layouts.next() }
        }
    }
    Component {
        id: aBattery
        Row {
            readonly property bool wanted: Power.present
            Tip { text: Power.percent + "% · " + Power.words }
            height: Theme.bar
            spacing: 7
            leftPadding: 4
            HoverHandler { id: cell; cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.show("battery", 0) }
            opacity: cell.hovered ? 0.75 : 1
            Fade on opacity {}
            DotBar {
                anchors.verticalCenter: parent.verticalCenter
                columns: 9
                rows: 4
                pitch: 3
                dot: 2
                value: Power.percent / 100
                color: Power.low ? Theme.alert : Theme.ink
                last: Power.low || Power.plugged ? Theme.second : Theme.ink
            }
            Dots { anchors.verticalCenter: parent.verticalCenter; text: Power.percent; pitch: 2; dot: 1.5; unlit: 0; color: Power.low ? Theme.alert : Theme.ink }
        }
    }
    Component {
        id: aTimer
        Item {
            id: glass
            Tip { text: Clocks.next?.name || "Timer" }
            readonly property bool wanted: Clocks.next !== null
            property bool counted: false
            onWantedChanged: count(wanted)
            Component.onCompleted: count(wanted)
            Component.onDestruction: count(false)
            function count(on: bool): void { if (on !== counted) { counted = on; Clocks.watchers += on ? 1 : -1; } }
            width: rest.width + 12
            height: Theme.bar
            Dots { id: rest; anchors.centerIn: parent; text: glass.wanted ? Clocks.words(Clocks.left(Clocks.next)) : ""; pitch: 2; dot: 1.5; unlit: 0; colon: Theme.second }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { Ui.side = 1; Ui.toggle("hub", root.monitor); } }
        }
    }
    Component {
        id: aPower
        Item {
            readonly property bool wanted: true
            width: 30
            height: Theme.bar
            Tip { text: "Power menu" }
            Rectangle { anchors.centerIn: parent; width: 30; height: 28; radius: Theme.knob(28); color: off.hovered ? Theme.raised : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }
            Icon { anchors.centerIn: parent; path: Icons.power; size: 16 }
            HoverHandler { id: off; cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Ui.leave(0, root.monitor) }
        }
    }
}
