pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs
import qs.parts
import qs.services
import qs.widgets

// Behind the status icons: switches, sliders and the battery.
Item {
    id: root
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property string network: wifi?.networks.values.find(n => n.connected)?.name ?? ""
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property var linked: Bluetooth.devices.values.filter(d => d.connected)

    width: Theme.panel
    implicitHeight: Ui.page ? sub.height : main.height

    Column {
        id: main
        width: parent.width
        spacing: Theme.gap
        opacity: Ui.page ? 0 : 1
        visible: opacity > 0
        x: Ui.page ? -40 : 0
        Fade on opacity { come: 200 }
        Glide on x { time: 0.26 }

        Grid {
            columns: 2
            spacing: Theme.gap
            Tile {
                name: Net.cable ? "Wired" : "Wi-Fi"
                icon.name: Net.cable ? Icons.cable : on ? Icons.wifi : Icons.wifiOff
                on: Net.cable !== null || root.wifi !== null && Networking.wifiEnabled
                note: Net.cable ? Net.cable.connection : !root.wifi ? "Not found" : !on ? "" : root.network || "Not connected"
                opens: true
                onClicked: if (Net.cable) { Ui.tab = 1; Ui.page = "network"; } else if (root.wifi) Networking.wifiEnabled = !Networking.wifiEnabled
                onOpened: { Ui.tab = Net.cable ? 1 : 0; Ui.page = "network"; }
            }
            Tile {
                name: "Bluetooth"
                icon.name: Icons.bluetooth
                enabled: root.adapter !== null
                on: root.adapter?.enabled ?? false
                note: !enabled ? "Not found" : !on ? "" : root.linked.length === 1 ? root.linked[0].name : root.linked.length ? root.linked.length + " devices" : ""
                opens: true
                onClicked: root.adapter.enabled = !root.adapter.enabled
                onOpened: Ui.page = "bluetooth"
            }
            Tile {
                readonly property var one: Net.vpns.find(v => Net.busy[v.id]) ?? null
                name: "VPN"
                icon.name: Icons.shield
                on: Net.vpnOn
                note: one || Net.busy.warp ? "Connecting" : Net.vpnOn ? Net.vpnName : Net.asking ? "Password required" : ""
                opens: true
                onClicked: Net.toggleVpn()
                onOpened: { Ui.tab = 2; Ui.page = "network"; }
                // A VPN that wants a password opens the place to type it.
                Connections { target: Net; function onAskingChanged(): void { if (Net.asking && !Ui.page) { Ui.tab = 2; Ui.page = "network"; } } }
            }
            Tile { name: "Night light"; icon.name: Icons.warm; on: Night.on; onClicked: Night.toggle(); Component.onCompleted: Night.refresh() }
            Tile {
                name: "Do not disturb"
                icon.name: on ? Icons.bellOff : Icons.bell
                on: Notifs.quiet
                onClicked: Notifs.hush(!Notifs.quiet, 0)
            }
            Tile { name: "Keep awake"; icon.name: Icons.eye; on: Awake.on; note: Awake.words; opens: true; onClicked: Awake.toggle(); onOpened: Ui.page = "battery" }
            Tile { name: Phones.phone?.type === "tablet" ? "Tablet" : "Phone"; icon.name: Phones.icon(Phones.phone ?? { type: "phone" }); on: Phones.near.length > 0; note: Phones.about; opens: true; onClicked: Ui.page = "phone"; onOpened: Ui.page = "phone" }
            Tile { name: "Game mode"; icon.name: Icons.pad; on: Game.on; onClicked: Game.toggle() }
            Tile {
                name: Moods.now?.name ?? "Mode"
                icon.name: Icons[Moods.now?.icon ?? "sliders"]
                on: Moods.active !== ""
                note: !on ? "" : Moods.asked ? "On" : "By itself"
                opens: true
                onClicked: if (on) Moods.end(true); else opened()
                onOpened: { Ui.close(); Prefs.visit("Modes"); }
            }
            Tile {
                readonly property int mode: PowerProfiles.profile
                name: "Power mode"
                icon.name: mode === PowerProfile.PowerSaver ? Icons.leaf : mode === PowerProfile.Performance ? Icons.bolt : Icons.even
                on: mode !== PowerProfile.Balanced
                note: mode === PowerProfile.PowerSaver ? "Saver" : mode === PowerProfile.Performance ? "Performance" : "Balanced"
                onClicked: PowerProfiles.profile = mode === PowerProfile.Balanced ? PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver : mode === PowerProfile.Performance ? PowerProfile.PowerSaver : PowerProfile.Balanced
            }
        }

        Rectangle {
            width: parent.width
            height: sliders.height + 24
            radius: Theme.round
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            Column {
                id: sliders
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 8
                Row {
                    width: parent.width
                    spacing: 8
                    Slider { enabled: Audio.sink !== null; width: parent.width - 46; icon: Audio.muted ? Icons.muted : Icons.sound; value: Audio.volume / Audio.most; said: Math.round(Audio.volume * 100); dim: Audio.muted; onMoved: Audio.set(value * Audio.most); onIconTapped: if (Audio.sink) Audio.sink.muted = !Audio.sink.muted }
                    Button { size: 38; icon.name: Audio.micMuted ? Icons.micOff : Icons.mic; on: !Audio.micMuted; enabled: Audio.source !== null; onClicked: Audio.source.muted = !Audio.source.muted }
                }
                Row {
                    width: parent.width
                    spacing: 8
                    Slider { width: parent.width - 46; icon: Icons.sun; value: Brightness.value; onMoved: Brightness.set(value) }
                    Button { size: 38; icon.name: Icons.more; onClicked: Ui.page = "bright" }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 60
            radius: Theme.round
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            visible: Power.present
            Column {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                Label { text: Power.percent + "%"; size: 15; strong: true; color: Power.low ? Theme.alert : Theme.ink }
                Swap { words: Power.words; size: 12; color: Theme.soft }
            }
            DotBar { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } columns: 24; rows: 4; pitch: 4; dot: 3; value: Power.percent / 100; color: Power.low ? Theme.alert : Theme.ink; last: Power.low || Power.plugged ? Theme.second : Theme.ink }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Ui.page = "battery" }
        }
    }

    Column {
        id: sub
        width: parent.width
        spacing: Theme.gap
        opacity: Ui.page ? 1 : 0
        visible: opacity > 0
        x: Ui.page ? 0 : 40
        Fade on opacity { come: 200 }
        Glide on x { time: 0.26 }
        property string page: ""      // the last one, which stays while it slides out
        Component.onCompleted: page = Ui.page
        Connections { target: Ui; function onPageChanged(): void { if (Ui.page) sub.page = Ui.page; } }

        Button { visible: ["battery", "sound", "bright", "network", "bluetooth", "phone"].includes(sub.page); parent: sub.parent; opacity: sub.opacity; x: parent.width - 32; z: 1; size: 32; icon.name: Icons.cog; onClicked: { Ui.close(); Prefs.visit(({ battery: "Power", drives: "About", sound: "Sound", bright: "Brightness", bluetooth: "Bluetooth", phone: "Phone" })[sub.page] ?? "Network"); } }
        Row {
            spacing: 10
            Button { size: 32; icon.name: Icons.back; onClicked: Ui.page = "" }
            Title { height: 32; verticalAlignment: Text.AlignVCenter; text: ({ bluetooth: "Bluetooth", sound: "Sound", battery: "Power", phone: "Phone", drives: "Drives", bright: "Brightness" })[sub.page] ?? "Network" }
        }
        // Going from one page to another keeps the panel open and slides the new one in.
        Item {
            width: parent.width
            height: view.item?.height ?? 0
            Loader {
                id: view
                width: parent.width
                active: sub.visible
                sourceComponent: ({ bluetooth: devices, sound: sounds, battery: power, phone: phones, drives: usb, bright: light })[sub.page] ?? networks
                onLoaded: arrive.restart()
                ParallelAnimation {
                    id: arrive
                    NumberAnimation { target: view; property: "y"; from: 14; to: 0; duration: Theme.t(300); easing.type: Easing.OutCubic }
                    NumberAnimation { target: view; property: "opacity"; from: 0; to: 1; duration: Theme.t(240) }
                }
            }
        }
        Component { id: sounds; SoundPanel {} }
        Component { id: power; PowerPanel {} }
        Component { id: phones; PhonePanel {} }
        Component { id: light; BrightPanel {} }
        Component { id: usb; DrivesPanel {} }
        Component { id: networks; NetworkPanel {} }
        Component {
            id: devices
            Column {
                spacing: Theme.gap
                DeviceShelf {}
                Entry { width: Theme.panel; icon: Icons.plus; name: "Pair device"; onTapped: { Ui.close(); Launch.app(["blueman-manager"], "", ""); } }
            }
        }
    }
}
