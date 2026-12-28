pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// One tile of the desktop. `kind` says what is in it (services/Tiles.qml).
Rectangle {
    id: root
    property string kind
    property bool live: true          // it can be seen
    property bool quiet: false        // while arranging: nothing in it can be clicked
    readonly property bool disc: ["weather", "processor", "memory", "battery", "picture", "phone"].includes(kind)
    readonly property date now: clock.date
    radius: disc ? height / 2 : 34
    color: Theme.ground
    SystemClock { id: clock; enabled: root.live; precision: root.kind === "clock" ? SystemClock.Seconds : SystemClock.Minutes }

    Loader {
        anchors.fill: parent
        enabled: !root.quiet
        sourceComponent: ({ clock: time, weather: sky, date: day, agenda: events, music: song, processor: ring, memory: ring, battery: ring, phone: ring, storage: disks, sound: bars, picture: dots, lyrics: words })[root.kind] ?? null
    }
    component Press: MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor }

    Component {
        id: time
        Item {
            Dots { anchors.horizontalCenter: parent.horizontalCenter; y: 28; text: Prefs.clock(root.now); pitch: 12; dot: 10; unlit: 0.09; colon: Qt.alpha(Theme.second, root.now.getSeconds() % 2 ? 0.35 : 1) }
            // With the date in a tile of its own, there is room for a greeting.
            Label {
                x: 28
                anchors { bottom: parent.bottom; bottomMargin: 20 }
                readonly property int hour: root.now.getHours()
                text: !Tiles.list.some(t => t.kind === "date") ? Qt.formatDateTime(root.now, "dddd, d MMMM") : hour < 5 ? "Good night" : hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening"
                size: 16
            }
            Press { onClicked: { Ui.side = 1; Ui.toggle("hub", ""); } }
        }
    }
    Component {
        id: sky
        Item {
            readonly property bool known: Weather.now !== null
            Icon { anchors.horizontalCenter: parent.horizontalCenter; y: parent.known ? 28 : 48; path: Weather.now?.icon ?? Icons.partly; size: 30; color: parent.known ? Theme.ink : Theme.soft }
            Row {
                visible: parent.known
                anchors.horizontalCenter: parent.horizontalCenter
                y: 72
                spacing: 4
                Dots { text: String(Weather.now?.warm ?? 0); pitch: 5; dot: 4; unlit: 0 }
                Rectangle { width: 8; height: 8; radius: 4; color: "transparent"; border { width: 2; color: Theme.ink } }
            }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: parent.known ? 118 : 92; text: !parent.known ? Prefs.now.place ? "No connection" : "Choose city" : Weather.days[0] ? Weather.days[0].low + "° / " + Weather.days[0].high + "°" : ""; size: 12; color: Theme.soft }
            Press { onClicked: if (parent.known) { Ui.side = 0; Ui.toggle("hub", ""); } else Prefs.visit("Weather") }
        }
    }
    Component {
        id: day
        Item {
            readonly property int first: Prefs.now.weekStart ?? 1
            readonly property int at: (root.now.getDay() - first + 7) % 7
            Label { x: 24; y: 22; text: Qt.formatDate(root.now, "MMMM"); size: 14; color: Theme.soft }
            Dots { x: 24; y: 52; text: Qt.formatDate(root.now, "dd"); pitch: 8; dot: 7; unlit: 0.09 }
            // The week, with today in red
            Row {
                x: 24
                anchors { bottom: parent.bottom; bottomMargin: 24 }
                spacing: (parent.width - 48 - 7 * 8) / 6
                Repeater { model: 7; Rectangle { required property int index; width: 8; height: 8; radius: 4; color: index === parent.parent.at ? Theme.second : index < parent.parent.at ? Theme.ink : Qt.alpha(Theme.ink, 0.2) } }
            }
            Press { onClicked: { Ui.side = 0; Ui.toggle("hub", ""); } }
        }
    }
    Component {
        id: events
        Item {
            readonly property var list: Agenda.ahead(root.now, 3)
            Column {
                x: 26
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 52
                spacing: 12
                Label { visible: !parent.parent.list.length; text: "No events"; size: 15; color: Theme.soft }
                Repeater {
                    model: parent.parent.list
                    Item {
                        id: event
                        required property var modelData
                        readonly property var from: new Date(modelData.from)
                        width: parent.width
                        height: 34
                        Label { width: 74; anchors.verticalCenter: parent.verticalCenter; text: event.from.toDateString() !== root.now.toDateString() ? Qt.formatDate(event.from, "ddd d") : event.modelData.day ? "Today" : Prefs.clock(event.from); size: 13; color: Theme.soft }
                        Label { x: 82; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; text: event.modelData.title; size: 14; strong: true }
                    }
                }
            }
            Press { onClicked: { Ui.side = 0; Ui.toggle("hub", ""); } }
        }
    }
    Component {
        id: ring
        DotRing {
            id: gauge
            readonly property var phone: Phones.phone
            readonly property bool there: root.kind !== "phone" || phone !== null && phone.battery >= 0
            readonly property real part: root.kind === "processor" ? Machine.processor : root.kind === "memory" ? Machine.memory : root.kind === "phone" ? (there ? phone.battery / 100 : 0) : Power.percent / 100
            anchors { fill: parent; margins: 13 }
            count: 44
            value: part
            Dots { visible: gauge.there; anchors.horizontalCenter: parent.horizontalCenter; y: 47; text: String(Math.round(gauge.part * 100)); pitch: 5; dot: 4; unlit: 0 }
            Icon { visible: !gauge.there; anchors.horizontalCenter: parent.horizontalCenter; y: 48; path: Icons.phone; size: 28; color: Theme.soft }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: 93; width: Math.min(implicitWidth, 104); text: root.kind === "phone" ? gauge.there ? gauge.phone.name : "Offline" : Tiles.kinds[root.kind].name; size: 12; color: Theme.soft }
            Press { onClicked: if (root.kind === "phone") Ui.visit("phone", ""); else if (root.kind === "battery") Ui.visit("battery", ""); else Load.shown = true }
        }
    }
    Component {
        id: words
        Item {
            Verse { visible: Lyrics.there; x: 22; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44; line: 40; size: 19 }
            Label { visible: !Lyrics.there; anchors.centerIn: parent; text: Media.title ? "No lyrics" : "No media"; size: 15; color: Theme.soft }
        }
    }
    Component {
        id: song
        Item {
            Item {
                id: disc
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                width: parent.height - 36
                height: width
                Halftone { anchors.fill: parent; visible: Media.cover !== ""; cells: 27; picture: Media.cover; spinning: Media.playing && root.live }
                DotRing { visible: Media.cover === ""; anchors.fill: parent; count: 36; dot: 4; value: 0; Icon { anchors.centerIn: parent; path: Icons.note; size: 30; color: Theme.soft } }
            }
            Column {
                anchors { left: disc.right; leftMargin: 20; right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                spacing: 3
                Label { width: parent.width; text: Media.title || "No media"; size: 16; strong: true; color: Media.title ? Theme.ink : Theme.soft }
                Label { visible: text !== ""; width: parent.width; text: Media.player?.trackArtist ?? ""; size: 13; color: Theme.soft }
                Item { width: 1; height: 6 }
                DotBar { columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: Theme.second }
                Item { width: 1; height: 7 }
                Row {
                    spacing: 6
                    Button { size: 34; icon: Icons.previous; filled: true; enabledHere: Media.player?.canGoPrevious ?? false; onTapped: Media.player.previous() }
                    Button { size: 34; icon: Media.playing ? Icons.pause : Icons.play; filled: true; on: Media.player !== null; enabledHere: Media.player?.canTogglePlaying ?? false; onTapped: Media.player.togglePlaying() }
                    Button { size: 34; icon: Icons.next; filled: true; enabledHere: Media.player?.canGoNext ?? false; onTapped: Media.player.next() }
                }
            }
        }
    }
    Component {
        id: disks
        Item {
            Column {
                x: 28
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 56
                spacing: 13
                Repeater { model: Disks.list.slice(0, 3); Disk { required property var modelData; width: parent.width; disk: modelData } }
            }
        }
    }
    Component { id: bars; Item { Spectre { anchors.centerIn: parent; watching: root.live && Media.playing; columns: 27; rows: 11; pitch: 11; dot: 8; unlit: 0.1 } } }
    Component { id: dots; Item { Halftone { anchors { fill: parent; margins: 12 } cells: 30; picture: Tiles.picture } Press { onClicked: Tiles.choose() } } }
}
