import QtQuick
import qs
import qs.parts
import qs.services

// A piece of the top bar while it is arranged: how it looks, without what it does.
Rectangle {
    id: root
    property string kind
    property bool lifted: false
    readonly property var it: kinds[kind] ?? null
    readonly property var kinds: ({
        workspaces: { name: "Workspaces", icon: "" }, title: { name: "Window title", icon: "" }, music: { name: "Media", icon: "" }, date: { name: "Date", icon: "" }, clock: { name: "Clock", icon: "" },
        notices: { name: "Notifications", icon: Icons.bell }, weather: { name: "Weather", icon: Icons.partly }, processor: { name: "Processor", icon: Icons.pulse }, record: { name: "Record", icon: Icons.film },
        tray: { name: "System tray", icon: Icons.box }, shelf: { name: "File shelf", icon: Icons.folder }, awake: { name: "Keep awake", icon: Icons.eye }, drives: { name: "USB drives", icon: Icons.usb }, phone: { name: "Phone", icon: Icons.phone }, bluetooth: { name: "Bluetooth", icon: Icons.bluetooth },
        vpn: { name: "VPN", icon: Icons.shield }, network: { name: "Network", icon: Icons.wifi }, layout: { name: "Keyboard layout", icon: Icons.keyboard }, brightness: { name: "Brightness", icon: Icons.sun }, sound: { name: "Sound", icon: Icons.sound },
        privacy: { name: "Privacy", icon: Icons.camera }, timer: { name: "Timer", icon: Icons.hourglass }, battery: { name: "Battery", icon: "" }, power: { name: "Power", icon: Icons.power }
    })
    width: inside.width + 18
    height: 32
    radius: Theme.knob(32)
    color: lifted || over.hovered ? Theme.raised : Theme.card
    border { width: 1; color: Qt.alpha(Theme.ink, lifted || over.hovered ? 0.6 : 0.22) }
    scale: lifted ? 1.14 : 1
    HoverHandler { id: over; cursorShape: Qt.OpenHandCursor }
    Row {
        id: inside
        x: 9
        height: parent.height
        Row { visible: root.kind === "workspaces"; anchors.verticalCenter: parent.verticalCenter; spacing: 7; Repeater { model: 4; Rectangle { required property int index; anchors.verticalCenter: parent?.verticalCenter; width: index ? 7 : 18; height: 7; radius: 3.5; color: index ? Theme.soft : Theme.ink } } }
        Label { visible: ["title", "date"].includes(root.kind); anchors.verticalCenter: parent.verticalCenter; text: root.kind === "date" ? Qt.formatDate(new Date(), Prefs.now.barDate || "ddd d") : "Window title"; size: 13; color: Theme.soft }
        Columns { visible: root.kind === "music"; anchors.verticalCenter: parent.verticalCenter; columns: 10; rows: 6; pitch: 3; dot: 2; values: [.3, .6, .9, .5, .7, .4, .8, .6, .3, .5] }
        Dots { visible: root.kind === "clock" || root.kind === "battery"; anchors.verticalCenter: parent.verticalCenter; text: root.kind === "clock" ? Prefs.clock(new Date()) : String(Power.percent); pitch: 2; dot: 1.5; unlit: 0; colon: Theme.second }
        Icon { visible: !!root.it?.icon; anchors.verticalCenter: parent.verticalCenter; path: root.it?.icon ?? ""; size: 17 }
    }
    Rectangle {
        visible: over.hovered && !root.lifted && root.it !== null
        anchors { top: parent.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        width: name.implicitWidth + 20; height: 26; radius: Theme.knob(26)
        color: Theme.ground
        Label { id: name; anchors.centerIn: parent; text: root.it?.name ?? ""; size: 12 }
    }
}
