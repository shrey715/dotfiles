pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Everything at a glance: the cards of the dashboard. The dock grows into it.
Row {
    id: root
    property bool quiet: false               // while arranging
    property string held: ""                 // the card being dragged
    signal dropped(card: string)
    signal asked(card: string, index: int, x: real, y: real)     // for its menu, while arranging
    readonly property int tall: 236
    readonly property date now: clock.date
    readonly property var kinds: ({ today, weather: sky, system: machine, network, music: song })
    readonly property var cards: Prefs.now.boardCards.filter(c => kinds[c])
    height: tall
    spacing: 12
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Component.onCompleted: { Load.watchers++; Disks.watchers++; Media.watchers++; Disks.refresh(); }
    Component.onDestruction: { Load.watchers--; Disks.watchers--; Media.watchers--; }

    Repeater {
        id: all
        model: ScriptModel { values: root.cards }
        Rectangle {
            id: card
            required property string modelData
            required property int index
            width: inside.item?.wide ?? 200
            height: root.tall
            radius: Theme.r(26)
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            z: drag.active ? 1 : 0
            transform: Translate { x: drag.active ? drag.activeTranslation.x : 0 }
            opacity: drag.active ? 0.92 : 1
            Loader { id: inside; anchors.fill: parent; enabled: !root.quiet; sourceComponent: root.kinds[card.modelData] }
            TapHandler { enabled: root.quiet; acceptedButtons: Qt.RightButton; onTapped: point => { const p = card.mapToItem(null, point.position.x, point.position.y); root.asked(card.modelData, card.index, p.x, p.y); } }
            DragHandler {
                id: drag
                enabled: root.quiet
                target: null
                yAxis.enabled: false
                cursorShape: Qt.ClosedHandCursor
                property real way: 0
                onActiveTranslationChanged: if (active) way = activeTranslation.x
                onActiveChanged: {
                    if (active) return;
                    // It goes where its middle is.
                    const middle = card.x + card.width / 2 + way, next = root.cards.filter(c => c !== card.modelData);
                    let to = 0;
                    for (let i = 0; i < all.count; i++) { const it = all.itemAt(i); if (it !== card && it.x + it.width / 2 < middle) to++; }
                    next.splice(to, 0, card.modelData);
                    Prefs.set("boardCards", next);
                }
            }
            Rectangle {
                visible: root.quiet && !drag.active
                anchors { right: parent.right; top: parent.top; margins: -7 }
                width: 28; height: 28; radius: 14
                color: Theme.second
                Icon { anchors.centerIn: parent; path: Icons.close; size: 11; color: Theme.ground }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Prefs.set("boardCards", root.cards.filter(c => c !== card.modelData)) }
            }
        }
    }

    Component {
        id: today
        Item {
            readonly property int wide: 238
            readonly property var list: Agenda.ahead(root.now, 4)
            Dots { x: 22; y: 22; text: Prefs.clock(root.now); pitch: 7; dot: 6; unlit: 0.08; colon: Theme.second }
            Label { x: 22; y: 82; text: Qt.formatDate(root.now, "dddd, d MMMM"); size: 13; color: Theme.soft }
            Column {
                x: 22; y: 116; width: parent.width - 40; spacing: 9
                Label { visible: !parent.parent.list.length; text: "No events"; size: 13; color: Theme.soft }
                Repeater {
                    model: parent.parent.list
                    Item {
                        id: event
                        required property var modelData
                        readonly property var from: new Date(modelData.from)
                        width: parent.width; height: 18
                        Label { width: 58; text: event.from.toDateString() !== root.now.toDateString() ? Qt.formatDate(event.from, "ddd d") : event.modelData.day ? "Today" : Prefs.clock(event.from); size: 13; color: Theme.soft }
                        Label { x: 62; width: parent.width - x; text: event.modelData.title; size: 13; strong: true }
                    }
                }
            }
            MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.PointingHandCursor; onClicked: Ui.toggle("hub", "") }
        }
    }
    Component {
        id: sky
        Item {
            readonly property int wide: 250
            readonly property bool known: Weather.now !== null
            Column {
                visible: !parent.known
                anchors.centerIn: parent
                spacing: 14
                Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Icons.partly; size: 34; color: Theme.soft }
                Pick { visible: !Prefs.now.place; anchors.horizontalCenter: parent.horizontalCenter; text: "Choose city"; onClicked: { Ui.close(); Prefs.visit("Weather"); } }
                Label { visible: Prefs.now.place !== null; anchors.horizontalCenter: parent.horizontalCenter; text: "No connection"; size: 13; color: Theme.soft }
            }
            Item {
                visible: parent.known
                anchors.fill: parent
                Icon { x: 22; y: 24; path: Weather.now?.icon ?? Icons.cloud; size: 34 }
                Dots { id: warm; x: 72; y: 24; text: String(Weather.now?.warm ?? 0); pitch: 5; dot: 4; unlit: 0 }
                Column { x: warm.x + warm.width + 12; y: 23; spacing: 1; Label { width: 246 - parent.x; text: Weather.now?.word ?? ""; size: 12; strong: true } Label { text: "Feels " + (Weather.now?.feels ?? "") + "°"; size: 12; color: Theme.soft } }
                Column {
                    x: 22; y: 86; width: parent.width - 44; spacing: 9
                    Repeater {
                        model: Weather.days.slice(1, 6)
                        Item {
                            required property var modelData
                            width: parent.width; height: 18
                            Label { anchors.verticalCenter: parent.verticalCenter; text: modelData.day; size: 13; color: Theme.soft }
                            Icon { x: 52; anchors.verticalCenter: parent.verticalCenter; path: modelData.icon; size: 17 }
                            Label { x: 92; anchors.verticalCenter: parent.verticalCenter; text: modelData.rain > 20 ? modelData.rain + "%" : ""; size: 12; color: Theme.soft }
                            Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: modelData.low + "° " + modelData.high + "°"; size: 13; strong: true }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: machine
        Item {
            readonly property int wide: 372
            readonly property var most: Load.apps.slice().sort((a, b) => b.cpu - a.cpu).slice(0, 4)
            Row {
                x: 20; y: 20; spacing: 12
                Repeater {
                    model: [["Processor", (Load.now?.cpu ?? 0) / 100, Load.now?.warm ? Math.round(Load.now.warm) + "°" : ""], ["Memory", Load.now ? Load.now.memory / Load.now.room : 0, Load.now ? Load.size(Load.now.memory) : ""], ["Storage", Disks.list[0]?.used ?? 0, Disks.list[0] ? Disks.words(Disks.list[0].free) + " free" : ""]]
                    Column {
                        id: one
                        required property var modelData
                        width: 102
                        spacing: 4
                        DotRing { anchors.horizontalCenter: parent.horizontalCenter; width: 78; height: 78; count: 28; dot: 4; value: one.modelData[1]; Dots { anchors.horizontalCenter: parent.horizontalCenter; y: 21; text: String(Math.round(one.modelData[1] * 100)); pitch: 3; dot: 2.4; unlit: 0 } Label { anchors.horizontalCenter: parent.horizontalCenter; y: 46; text: ["CPU", "RAM", "Disk"][["Processor", "Memory", "Storage"].indexOf(one.modelData[0])]; size: 10; color: Theme.soft } }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: one.modelData[2]; size: 12; color: Theme.soft }
                    }
                }
            }
            Column {
                x: 22; y: 136; width: parent.width - 44; spacing: 7
                Repeater {
                    model: parent.parent.most
                    Item {
                        id: app
                        required property var modelData
                        width: parent.width; height: 16
                        Label { width: 150; anchors.verticalCenter: parent.verticalCenter; text: app.modelData.title; size: 12 }
                        DotBar { x: 158; anchors.verticalCenter: parent.verticalCenter; columns: 20; pitch: 6; dot: 4; value: Math.min(1, app.modelData.cpu / Math.max(10, app.parent.parent.most[0]?.cpu ?? 10)) }
                        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: app.modelData.cpu.toFixed(app.modelData.cpu < 10 ? 1 : 0) + "%"; size: 12; color: Theme.soft }
                    }
                }
            }
            MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.PointingHandCursor; onClicked: { Ui.close(); Load.shown = true; } }
        }
    }
    Component {
        id: network
        Item {
            readonly property int wide: 206
            Row { x: 20; y: 18; spacing: 8
                Icon { anchors.verticalCenter: parent.verticalCenter; path: Net.cable ? Icons.cable : Net.main ? Icons.wifi : Icons.wifiOff; size: 16 }
                Label { width: Math.min(implicitWidth, 140); text: Net.main?.connection || "Not connected"; size: 13; strong: true }
            }
            Column { x: 20; y: 46; spacing: 3
                Row { spacing: 6; Icon { path: Icons.down; size: 13; color: Theme.soft; anchors.verticalCenter: parent.verticalCenter } Label { text: Load.size(Load.now?.down ?? 0) + "/s"; size: 12 } }
                Row { spacing: 6; Icon { path: Icons.up; size: 13; color: Theme.soft; anchors.verticalCenter: parent.verticalCenter } Label { text: Load.size(Load.now?.up ?? 0) + "/s"; size: 12 } }
            }
            // The last minute, as tall as its highest
            Columns { x: 22; anchors { bottom: parent.bottom; bottomMargin: 20 } columns: 27; rows: 14; pitch: 6; dot: 4.4; unlit: 0.09; values: { const d = Load.past.down.slice(-27), most = Math.max(2e4, ...d); return [...Array(27 - d.length).fill(0), ...d.map(v => v / most * 0.95)]; } }
            MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.PointingHandCursor; onClicked: Ui.visit("network", "") }
        }
    }
    Component {
        id: song
        Item {
            readonly property int wide: 212
            Halftone { visible: Media.cover !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: 18; width: 108; height: 108; cells: 25; picture: Media.cover; spinning: Media.playing }
            DotRing { visible: Media.cover === ""; anchors.horizontalCenter: parent.horizontalCenter; y: 18; width: 108; height: 108; count: 32; dot: 4; Icon { anchors.centerIn: parent; path: Icons.note; size: 26; color: Theme.soft } }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: 134; width: Math.min(implicitWidth, 180); text: Media.title || "No media"; size: 14; strong: true; color: Media.title ? Theme.ink : Theme.soft }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: 154; width: Math.min(implicitWidth, 180); text: Media.player?.trackArtist ?? ""; size: 12; color: Theme.soft }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 184; spacing: 6
                Button { size: 34; icon.name: Icons.previous; filled: true; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
                Button { size: 34; icon.name: Media.playing ? Icons.pause : Icons.play; filled: true; on: Media.player !== null; enabled: Media.player?.canTogglePlaying ?? false; onClicked: Media.player.togglePlaying() }
                Button { size: 34; icon.name: Icons.next; filled: true; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
            }
        }
    }
}
