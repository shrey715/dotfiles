pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Timers, alarms and the time elsewhere.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    Component.onCompleted: { Clocks.watchers++; Clocks.seeZones(); }
    Component.onDestruction: Clocks.watchers--
    property string wide: ""         // the alarm that is folded out
    SystemClock { id: minute; precision: SystemClock.Minutes; onDateChanged: Clocks.now = Date.now() }

    component Block: Rectangle {
        default property alias rows: inner.data
        width: root.width
        height: inner.height + 24
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Column { id: inner; x: 12; y: 12; width: parent.width - 24; spacing: 8 }
    }

    Block {
        Repeater {
            model: ScriptModel { values: Clocks.timers; objectProp: "id" }
            Item {
                id: timer
                required property var modelData
                readonly property var it: Clocks.timers.find(t => t.id === modelData.id) ?? modelData
                width: parent?.width ?? 0
                height: 48
                Dots { id: count; x: 6; y: 6; text: Clocks.words(Clocks.left(timer.it)); pitch: 4; dot: 3; unlit: 0; color: timer.it.ends ? Theme.ink : Theme.soft; colon: Theme.second }
                Label { anchors { left: count.right; leftMargin: 14; right: keys.left; rightMargin: 8 } y: 10; text: timer.it.name; color: Theme.soft }
                DotBar { x: 6; y: 40; columns: Math.floor((parent.width - 12) / pitch); pitch: 5; dot: 3; value: Clocks.left(timer.it) / timer.it.total; last: Theme.second }
                Row { id: keys; anchors { right: parent.right; rightMargin: 2 } spacing: 6; Button { size: 32; icon: timer.it.ends ? Icons.pause : Icons.play; filled: true; onTapped: Clocks.hold(timer.it.id) } Button { size: 32; icon: Icons.close; onTapped: Clocks.drop(timer.it.id) } }
            }
        }
        Row { spacing: 6; Repeater { model: [5, 10, 25, 45]; Pick { required property int modelData; text: modelData + " min"; onTapped: Clocks.set(modelData * 60000, "") } } }
        Field { id: typed; width: parent.width; hint: "New timer: 10 min title"; onAccepted: { const t = Clocks.time(text); if (t) { Clocks.set(t.ms, t.name); text = ""; } } }
    }

    Block {
        Repeater {
            model: ScriptModel { values: [...Clocks.alarms].sort((a, b) => a.time.localeCompare(b.time)); objectProp: "id" }
            Item {
                id: alarm
                required property var modelData
                readonly property var it: Clocks.alarms.find(a => a.id === modelData.id) ?? modelData
                readonly property bool open: root.wide === modelData.id
                width: parent?.width ?? 0
                height: open ? 86 : 44
                clip: true
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Item {
                    width: parent.width
                    height: 44
                    opacity: alarm.it.on ? 1 : 0.5
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.wide = alarm.open ? "" : alarm.modelData.id }
                    Label { id: at; x: 6; anchors.verticalCenter: parent.verticalCenter; text: { const [h, m] = alarm.it.time.split(":").map(Number); return Prefs.clock(new Date(2000, 0, 1, h, m)); } size: 19; strong: true }
                    Column {
                        anchors { left: at.right; leftMargin: 14; right: parent.right; rightMargin: 100; verticalCenter: parent.verticalCenter }
                        Label { width: parent.width; visible: text !== ""; text: alarm.it.name; size: 13 }
                        Label { width: parent.width; text: Clocks.when(alarm.it); size: 12; color: Theme.soft }
                    }
                }
                Row { anchors { right: parent.right; rightMargin: 2 } height: 44; spacing: 8; Switch { anchors.verticalCenter: parent.verticalCenter; on: alarm.it.on; onToggled: Clocks.change(alarm.it.id, { on: !on }) } Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.close; onTapped: Clocks.forget(alarm.it.id) } }
                Row {
                    y: 48
                    spacing: 5
                    visible: alarm.open
                    Repeater {
                        model: [1, 2, 3, 4, 5, 6, 0]
                        Pick {
                            required property int modelData
                            readonly property var days: alarm.it.days ?? []
                            width: 44
                            text: Qt.locale().dayName(modelData, Locale.ShortFormat).slice(0, 2)
                            on: days.includes(modelData)
                            onTapped: Clocks.change(alarm.it.id, { on: true, days: on ? days.filter(d => d !== modelData) : [...days, modelData] })
                        }
                    }
                }
            }
        }
        Field { width: parent.width; hint: "New alarm: 7:30 title"; onAccepted: { const a = Clocks.clock(text); if (a) { Clocks.alarm(a.time, a.name); text = ""; } } }
    }

    Block {
        Repeater {
            model: Clocks.elsewhere
            Item {
                id: far
                required property var modelData
                readonly property var it: Clocks.there(modelData)
                width: parent?.width ?? 0
                height: 42
                HoverHandler { id: over }
                Column { x: 6; anchors.verticalCenter: parent.verticalCenter; Label { text: far.modelData.name; strong: true } Label { text: far.it.note; size: 12; color: Theme.soft } }
                Label { anchors { right: parent.right; rightMargin: over.hovered ? 42 : 6; verticalCenter: parent.verticalCenter } text: far.it.time; size: 19; strong: true }
                Button { visible: over.hovered; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } size: 30; icon: Icons.close; onTapped: Prefs.set("clocks", Clocks.zones.filter(z => z !== far.modelData.zone)) }
            }
        }
        Field { id: city; width: parent.width; hint: "Add city"; onAccepted: if (cities.found[0]) cities.take(cities.found[0]) }
        Process { id: names; running: city.input.activeFocus && !cities.all.length; command: ["timedatectl", "list-timezones"]; stdout: StdioCollector { onStreamFinished: cities.all = text.trim().split("\n") } }
        Flow {
            id: cities
            property var all: []
            readonly property var found: { const w = city.text.trim().toLowerCase().replace(/ /g, "_"); return w.length < 2 ? [] : all.filter(z => z.includes("/") && z.toLowerCase().includes(w) && !Clocks.zones.includes(z)).slice(0, 5); }
            function take(zone: string): void { Prefs.set("clocks", [...Clocks.zones, zone]); city.text = ""; }
            width: parent.width
            spacing: 6
            visible: found.length > 0
            Repeater { model: cities.found; Pick { required property string modelData; text: modelData.split("/").pop().replace(/_/g, " "); onTapped: cities.take(modelData) } }
        }
    }
}
