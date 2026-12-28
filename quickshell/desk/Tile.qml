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
    readonly property bool small: width < 200
    readonly property bool tall: height > 200
    readonly property bool disc: ["processor", "memory", "battery", "picture", "phone"].includes(kind) && small
    readonly property date now: clock.date
    radius: disc && Prefs.now.round >= 0.5 ? height / 2 : Theme.r(34)
    // Where the accent fills things, the small date is one of them.
    readonly property bool filled: Prefs.now.fillOn && kind === "date" && small
    color: filled ? Theme.second : Qt.alpha(Theme.ground, quiet ? 0.9 : bare ? 0 : Prefs.now.deskGlass)
    border { width: bare ? 0 : Theme.hair || 1; color: Theme.hair ? Theme.line : Qt.alpha(Theme.ink, 0.07) }
    readonly property bool bare: kind === "hero" && !quiet     // nothing behind it
    SystemClock { id: clock; enabled: root.live; precision: root.kind === "clock" ? SystemClock.Seconds : SystemClock.Minutes }

    Loader {
        anchors.fill: parent
        enabled: !root.quiet
        sourceComponent: ({ clock: time, weather: sky, date: day, agenda: events, music: song, processor: ring, memory: ring, battery: ring, phone: ring, storage: disks, sound: bars, picture: dots, lyrics: words, system: machine, usage: spent, hero: big })[root.kind] ?? null
    }
    component Press: MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor }

    Component {
        id: time
        Item {
            // On a small tile the hours stand on the minutes.
            Column {
                visible: root.small
                anchors.centerIn: parent
                spacing: 14
                Repeater { model: Prefs.clock(root.now).padStart(5, "0").split(":"); Dots { required property string modelData; required property int index; text: modelData; pitch: 8; dot: 6.5; unlit: 0.08; color: index ? Theme.ink : Theme.ink } }
            }
            Dots { visible: !root.small; anchors.horizontalCenter: parent.horizontalCenter; y: 26; text: Prefs.clock(root.now); pitch: 12; dot: 10; unlit: 0.07; colon: Qt.alpha(Theme.second, root.now.getSeconds() % 2 ? 0.35 : 1) }
            Item {
                visible: !root.small
                x: 28
                width: parent.width - 56
                anchors { bottom: parent.bottom; bottomMargin: 18 }
                height: 20
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property int hour: root.now.getHours()
                    // With the date in a tile of its own, there is room for a greeting.
                    text: !Tiles.list.some(t => t.kind === "date") ? Qt.formatDateTime(root.now, "dddd, d MMMM") : hour < 5 ? "Good night" : hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening"
                    size: 15
                }
                // The minute, five seconds to a dot
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    Repeater { model: 12; Rectangle { required property int index; readonly property int now: Math.floor(root.now.getSeconds() / 5); width: 4; height: 4; radius: 2; color: index === now ? Theme.second : Qt.alpha(Theme.ink, index < now ? 0.8 : 0.16) } }
                }
            }
            Press { onClicked: { Ui.side = 1; Ui.toggle("hub", ""); } }
        }
    }
    // The time on the wallpaper itself, and the day beside it
    Component {
        id: big
        Item {
            readonly property int hour: root.now.getHours()
            QtObject { id: face; readonly property color color: Walls.ink }
            Dots { id: huge; y: 12; text: Prefs.clock(root.now); pitch: root.small || root.width < 400 ? 13 : 20; dot: pitch * 0.84; unlit: 0; color: face.color; colon: Qt.alpha(Theme.second, root.now.getSeconds() % 2 ? 0.4 : 1) }
            Column {
                anchors { left: huge.right; leftMargin: 28; bottom: huge.bottom }
                visible: root.width > 400
                spacing: 4
                Label { text: parent.parent.hour < 5 ? "Good night" : parent.parent.hour < 12 ? "Good morning" : parent.parent.hour < 18 ? "Good afternoon" : "Good evening"; size: 15; color: face.color }
                Label { text: Qt.formatDate(root.now, "dddd"); size: 15; color: Qt.alpha(face.color, 0.75) }
                Label { text: Qt.formatDate(root.now, "d MMMM"); size: 15; color: Qt.alpha(face.color, 0.75) }
            }
            Press { onClicked: { Ui.side = 1; Ui.toggle("hub", ""); } }
        }
    }
    Component {
        id: sky
        Item {
            id: air
            readonly property bool known: Weather.now !== null
            Column {
                visible: !air.known
                anchors.centerIn: parent
                spacing: 12
                Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Icons.partly; size: 30; color: Theme.soft }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Prefs.now.place ? "No connection" : "Choose city"; size: 13; color: Theme.soft }
            }
            Item {
                visible: air.known
                width: root.small ? parent.width : 150
                height: 168
                DotIcon { x: 22; y: 15; path: Weather.now?.icon ?? Icons.partly }
                Row {
                    x: 24
                    y: 68
                    spacing: 5
                    Dots { text: String(Weather.now?.warm ?? 0); pitch: 6; dot: 5; unlit: 0 }
                    Rectangle { width: 9; height: 9; radius: 4.5; color: "transparent"; border { width: 2; color: Theme.second } }
                }
                Label { x: 24; y: 126; width: parent.width - 36; text: Weather.days[0] ? Weather.days[0].low + "° / " + Weather.days[0].high + "°" : Weather.now?.word ?? ""; size: 13; color: Theme.soft }
            }
            // The next hours
            Row {
                visible: air.known && !root.small
                anchors { right: parent.right; rightMargin: 24 }
                y: 24
                spacing: 0
                Repeater {
                    model: Weather.hours.slice(0, 4)
                    Item {
                        required property var modelData
                        width: 44
                        height: 120
                        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: modelData.hour.slice(0, 2); size: 12; color: Theme.soft }
                        DotIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 36; path: modelData.icon; cells: 13 }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 102; text: modelData.warm + "°"; size: 13; strong: true }
                    }
                }
            }
            // And the next days
            Column {
                visible: air.known && root.tall
                x: 24
                y: 176
                width: parent.width - 48
                spacing: 9
                Repeater {
                    model: root.tall ? Weather.days.slice(1, 6) : []
                    Item {
                        id: day
                        required property var modelData
                        width: parent.width
                        height: 20
                        Label { anchors.verticalCenter: parent.verticalCenter; text: day.modelData.day; size: 13; color: Theme.soft }
                        Icon { x: 58; anchors.verticalCenter: parent.verticalCenter; path: day.modelData.icon; size: 17 }
                        Label { x: 92; anchors.verticalCenter: parent.verticalCenter; text: day.modelData.rain > 20 ? day.modelData.rain + "%" : ""; size: 12; color: Theme.soft }
                        // From the lowest to the highest, on the scale of the week
                        Row {
                            id: span
                            anchors { right: high.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            spacing: 3
                            readonly property var all: Weather.days.slice(1, 6)
                            readonly property real low: Math.min(...all.map(d => d.low))
                            readonly property real high_: Math.max(...all.map(d => d.high))
                            Repeater { model: 14; Rectangle { required property int index; readonly property real at: span.low + (span.high_ - span.low) * index / 13; width: 4; height: 4; radius: 2; anchors.verticalCenter: parent?.verticalCenter; color: at >= day.modelData.low - 0.5 && at <= day.modelData.high + 0.5 ? Theme.ink : Qt.alpha(Theme.ink, 0.14) } }
                        }
                        Label { anchors { right: span.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: day.modelData.low + "°"; size: 13; color: Theme.soft }
                        Label { id: high; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 28; horizontalAlignment: Text.AlignRight; text: day.modelData.high + "°"; size: 13; strong: true }
                    }
                }
            }
            Press { onClicked: if (air.known) { Ui.side = 0; Ui.toggle("hub", ""); } else Prefs.visit("Weather") }
        }
    }
    Component {
        id: day
        Item {
            id: today
            readonly property int first: Prefs.now.weekStart < 0 ? Qt.locale().firstDayOfWeek % 7 : Prefs.now.weekStart
            readonly property int at: (root.now.getDay() - first + 7) % 7
            readonly property int before: (new Date(root.now.getFullYear(), root.now.getMonth(), 1).getDay() - first + 7) % 7
            readonly property int days: new Date(root.now.getFullYear(), root.now.getMonth() + 1, 0).getDate()
            Label { x: 24; y: 22; text: Qt.formatDate(root.now, root.small ? "dddd" : "MMMM"); size: 14; color: root.filled ? Theme.ground : Theme.soft }
            Dots { visible: root.small; x: 24; y: 54; text: Qt.formatDate(root.now, "dd"); pitch: 8; dot: 7; unlit: 0.07; color: root.filled ? Theme.ground : Theme.ink }
            // The week, with today in red
            Row {
                visible: root.small
                x: 24
                anchors { bottom: parent.bottom; bottomMargin: 26 }
                spacing: (parent.width - 48 - 7 * 7) / 6
                Repeater { model: 7; Rectangle { required property int index; width: 7; height: 7; radius: 3.5; readonly property color face: root.filled ? Theme.ground : Theme.ink; color: index === today.at ? root.filled ? Theme.ink : Theme.second : index < today.at ? face : Qt.alpha(face, 0.22) } }
            }
            // The month
            Dots { visible: !root.small; anchors { right: parent.right; rightMargin: 24 } y: 22; text: Qt.formatDate(root.now, "dd"); pitch: 4; dot: 3; unlit: 0 }
            Grid {
                visible: !root.small
                x: 18
                y: 68
                columns: 7
                Repeater {
                    model: root.small ? 0 : 7
                    Label { required property int index; width: (today.width - 36) / 7; height: 30; horizontalAlignment: Text.AlignHCenter; text: Qt.locale().dayName((index + today.first) % 7, Locale.ShortFormat).slice(0, 2); size: 12; color: Theme.soft }
                }
                Repeater {
                    model: root.small ? 0 : today.before + today.days
                    Item {
                        id: cell
                        required property int index
                        readonly property int date: index - today.before + 1
                        readonly property bool on: date === root.now.getDate()
                        width: (today.width - 36) / 7
                        height: 38
                        Rectangle { visible: cell.on; anchors.centerIn: parent; width: 32; height: 32; radius: 16; color: Theme.second }
                        Label { anchors.centerIn: parent; visible: cell.date > 0; text: cell.date; size: 14; value: true; strong: cell.on; color: cell.on ? Theme.ground : cell.date < root.now.getDate() ? Qt.alpha(Theme.ink, 0.38) : Theme.ink }
                    }
                }
            }
            Press { onClicked: { Ui.side = 0; Ui.toggle("hub", ""); } }
        }
    }
    // Three rings side by side
    Component {
        id: machine
        Item {
            Row {
                anchors.centerIn: parent
                spacing: 12
                Repeater {
                    model: [["Processor", () => Machine.processor], ["Memory", () => Machine.memory], Power.present ? ["Battery", () => Power.percent / 100] : ["Storage", () => Disks.list[0]?.used ?? 0]]
                    Column {
                        id: one
                        required property var modelData
                        readonly property real part: modelData[1]()
                        spacing: 9
                        DotRing {
                            width: 90; height: 90
                            count: 32
                            dot: 4
                            value: one.part
                            Dots { anchors.centerIn: parent; text: String(Math.round(one.part * 100)); pitch: 4; dot: 3; unlit: 0 }
                        }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: one.modelData[0]; size: 12; color: Theme.soft }
                    }
                }
            }
            Press { onClicked: Load.shown = true }
        }
    }
    // How long this was used today, and on the six days before
    Component {
        id: spent
        Item {
            id: used
            readonly property var week: { Usage.days; return [6, 5, 4, 3, 2, 1, 0].map(i => { const d = new Date(root.now); d.setDate(d.getDate() - i); return { sum: Usage.sum(Qt.formatDate(d, "yyyy-MM-dd")), name: Qt.formatDate(d, "ddd").slice(0, 1) }; }); }
            readonly property real most: Math.max(3600, ...week.map(d => d.sum))
            readonly property int minutes: Math.round(week[6].sum / 60)
            Label { x: 24; y: 22; text: "Screen time"; size: 14; color: Theme.soft }
            Dots { x: 24; y: 58; text: Math.floor(used.minutes / 60) + ":" + String(used.minutes % 60).padStart(2, "0"); pitch: root.small ? 6 : 7; dot: root.small ? 5 : 6; unlit: 0; colon: Theme.second }
            Label { x: 24; anchors { bottom: parent.bottom; bottomMargin: 22 } text: "Today"; size: 13; color: Theme.soft }
            Row {
                visible: !root.small
                anchors { right: parent.right; rightMargin: 26; bottom: parent.bottom; bottomMargin: 20 }
                spacing: 10
                Repeater {
                    model: used.week
                    Column {
                        id: one
                        required property var modelData
                        required property int index
                        spacing: 7
                        Column {
                            spacing: 3
                            Repeater { model: 12; Rectangle { required property int index; readonly property bool lit: 12 - index <= Math.round(one.modelData.sum / used.most * 12); width: 6; height: 6; radius: 3; color: !lit ? Qt.alpha(Theme.ink, 0.1) : one.index === 6 ? Theme.second : Theme.ink } }
                        }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: one.modelData.name; size: 11; color: Theme.soft }
                    }
                }
            }
            Press { onClicked: Prefs.visit("Screen time") }
        }
    }
    Component {
        id: events
        Item {
            readonly property var list: Agenda.ahead(root.now, root.tall ? 7 : 3)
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
            Verse { visible: Lyrics.there; x: 22; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44; line: 40; size: 17 }
            Label { visible: !Lyrics.there; anchors.centerIn: parent; text: Media.title ? "No lyrics" : "No media"; size: 15; color: Theme.soft }
        }
    }
    Component {
        id: song
        Item {
            id: tune
            readonly property bool there: Media.player !== null
            component Cover: Item {
                Halftone { anchors.fill: parent; visible: Media.cover !== ""; cells: root.tall ? 37 : 27; picture: Media.cover; spinning: Media.playing && root.live }
                DotRing { visible: Media.cover === ""; anchors.fill: parent; count: 36; dot: 4; value: 0; Icon { anchors.centerIn: parent; path: Icons.note; size: 28; color: Theme.soft } }
            }
            component Keys: Row {
                spacing: 6
                Button { size: 34; icon: Icons.previous; filled: true; enabledHere: Media.player?.canGoPrevious ?? false; onTapped: Media.player.previous() }
                Button { size: 34; icon: Media.playing ? Icons.pause : Icons.play; filled: true; on: tune.there; enabledHere: Media.player?.canTogglePlaying ?? false; onTapped: Media.player.togglePlaying() }
                Button { size: 34; icon: Icons.next; filled: true; enabledHere: Media.player?.canGoNext ?? false; onTapped: Media.player.next() }
            }
            // Small: the record, and a click plays or pauses it
            Cover { visible: root.small; anchors { fill: parent; margins: 16 } }
            Press { visible: root.small && tune.there; onClicked: Media.player.togglePlaying() }

            Cover { id: disc; visible: !root.small && !root.tall; x: 18; anchors.verticalCenter: parent.verticalCenter; width: parent.height - 36; height: width }
            Label { visible: !tune.there && !root.small && !root.tall; anchors { left: disc.right; leftMargin: 22; verticalCenter: parent.verticalCenter } text: "No media"; size: 15; color: Theme.soft }
            Column {
                visible: tune.there && !root.small && !root.tall
                anchors { left: disc.right; leftMargin: 20; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                spacing: 3
                Label { width: parent.width; text: Media.title; size: 16; strong: true }
                Label { visible: text !== ""; width: parent.width; text: Media.player?.trackArtist ?? ""; size: 13; color: Theme.soft }
                Item { width: 1; height: 7 }
                DotBar { columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: Theme.second }
                Item { width: 1; height: 8 }
                Keys {}
            }
            // Large: the record above, and the words of the song or its sound under it
            Column {
                visible: root.tall
                anchors.horizontalCenter: parent.horizontalCenter
                y: 24
                width: parent.width - 48
                spacing: 4
                Cover { anchors.horizontalCenter: parent.horizontalCenter; width: 158; height: 158 }
                Item { width: 1; height: 6 }
                Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: Media.title || "No media"; size: 16; strong: true; color: tune.there ? Theme.ink : Theme.soft }
                Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: Media.player?.trackArtist ?? ""; size: 13; color: Theme.soft }
                Item { width: 1; height: 4 }
                DotBar { visible: tune.there; columns: Math.floor(parent.width / pitch); pitch: 6; dot: 4; value: Media.progress; last: Theme.second }
                Item { width: 1; height: 6 }
                Keys { visible: tune.there; anchors.horizontalCenter: parent.horizontalCenter }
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
    Component {
        id: bars
        Item {
            readonly property int across: Math.floor((parent.width - 40) / 11)
            Spectre { visible: Media.playing; anchors.centerIn: parent; watching: root.live && Media.playing; columns: Math.min(60, parent.across); rows: 11; pitch: 11; dot: 8; unlit: 0.07 }
            // Silence is a line.
            Columns { visible: !Media.playing; anchors.centerIn: parent; columns: Math.min(60, parent.across); rows: 11; pitch: 11; dot: 8; unlit: 0.07; last: Qt.alpha(Theme.ink, 0.45); values: Array(Math.min(60, parent.across)).fill(1 / 11) }
        }
    }
    Component { id: dots; Item { Halftone { anchors { fill: parent; margins: root.small ? 12 : 26 } cells: root.small ? 30 : 60; picture: Tiles.picture } Press { onClicked: Tiles.choose() } } }
}
