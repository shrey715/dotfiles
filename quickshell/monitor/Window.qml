pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Quickshell
import qs
import qs.parts
import qs.services

// The processor, memory, heat and network, and which apps use them.
FloatingWindow {
    id: root
    title: "System monitor"
    visible: Load.shown
    implicitWidth: 940
    implicitHeight: 700
    color: Theme.ground
    onClosed: Load.shown = false
    Shortcut { sequence: "Escape"; onActivated: if (search.text) search.text = ""; else Load.shown = false }

    property bool hour: false        // the cards show the last hour instead of the last minute
    property int by: 0               // processor, memory, name
    property string wide: ""         // the app that is folded out
    property var order: []           // keys. It stands still while the pointer is on the list, so nothing slips away.
    readonly property var found: {
        const words = search.text.trim().toLowerCase();
        return Load.apps.filter(a => words ? (a.title + " " + a.name).toLowerCase().includes(words) : a.memory > 8e6 || a.cpu >= 0.1);
    }
    onFoundChanged: sort(false)
    onByChanged: sort(true)
    function sort(now: bool): void {
        const all = [...found].sort((a, b) => by === 2 ? a.title.localeCompare(b.title) : (by ? b.memory - a.memory : b.cpu - a.cpu) || b.memory - a.memory).map(a => a.key);
        if (now || !over.hovered) { order = all; return; }
        const old = order.filter(k => all.includes(k));
        order = [...old, ...all.filter(k => !old.includes(k))];
    }

    component Card: Rectangle {
        id: card
        property string name
        property string value
        property string note
        property var past: []
        width: 219
        height: 158
        radius: Theme.r(24)
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Label { x: 18; y: 14; text: card.name; size: 13; color: Theme.soft }
        Label { anchors { right: parent.right; rightMargin: 18 } y: 14; text: card.note; value: true; size: 12; color: Theme.soft }
        Dots { x: 18; y: 42; text: card.value; pitch: 4; dot: 3; unlit: 0 }
        Columns { x: 18; anchors { bottom: parent.bottom; bottomMargin: 16 } values: card.past; columns: 36; rows: 10; pitch: 5; dot: 3; unlit: 0.1 }
    }
    Row {
        x: 20
        y: 20
        spacing: 8
        readonly property var now: Load.now
        Card { name: "Processor"; value: (Load.now?.cpu ?? 0) + "%"; past: root.hour ? History.columns(History.cpu, 36) : Load.past.cpu; note: root.hour ? "Average " + Math.round(History.mean(History.cpu) * 100) + "%" : "" }
        Card { name: "Memory"; value: Math.round((Load.now?.memory ?? 0) / (Load.now?.room ?? 1) * 100) + "%"; note: Load.now ? Load.size(Load.now.memory) + " of " + Load.size(Load.now.room) : ""; past: root.hour ? History.columns(History.memory, 36) : Load.past.memory }
        Card { name: "Temperature"; value: Load.now?.warm ? Load.now.warm + " C" : "-"; note: root.hour && History.warm.length ? "Peak " + Math.round(Math.max(...History.warm)) + " C" : Load.now?.fan ? "Fan " + Load.now.fan : ""; past: root.hour ? History.columns(History.warm, 36).map(v => Math.max(0, (v - 30) / 70)) : Load.past.warm }
        Card {
            readonly property real most: Math.max(1e5, ...Load.past.down)
            name: "Network"
            note: "Up " + Net.rate(Load.now?.up ?? 0)
            value: { const n = Load.now?.down ?? 0; return n >= 1e6 ? Math.round(n / 1e6) + " MB" : Math.round(n / 1e3) + " KB"; }
            past: Load.past.down.map(v => v / most)
        }
    }

    Tabs { x: 20; y: 194; width: 340; names: ["Processor", "Memory", "Name"]; current: root.by; onPicked: index => root.by = index }
    Tabs { x: 376; y: 194; width: 220; names: ["Minute", "Hour"]; current: root.hour ? 1 : 0; onPicked: index => root.hour = index === 1 }
    Field { id: search; anchors { right: parent.right; rightMargin: 20 } y: 194; width: 250; hint: "Search"; Component.onCompleted: input.forceActiveFocus() }

    ListView {
        id: list
        Free { view: list }
        T.ScrollBar.vertical: Rail {}
        x: 20
        y: 248
        width: parent.width - 40
        height: parent.height - y - 14
        clip: true
        spacing: 2
        rebound: Settle {}
        HoverHandler { id: over; onHoveredChanged: if (!hovered) root.sort(true) }
        model: ScriptModel { values: root.order }
        move: Transition { NumberAnimation { property: "y"; duration: Theme.t(260); easing.type: Easing.OutCubic } }
        displaced: Transition { NumberAnimation { property: "y"; duration: Theme.t(260); easing.type: Easing.OutCubic } }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(140) } }
        delegate: Rectangle {
            id: row
            required property string modelData
            property var it: null
            readonly property var next: root.found.find(a => a.key === modelData) ?? null
            onNextChanged: if (next) it = next   // the last one stays while the row leaves
            Component.onCompleted: it = next
            readonly property bool open: root.wide === modelData
            readonly property bool ours: (it?.mine ?? false) && !it?.needed
            width: list.width
            height: 46 + (open ? parts.height + 10 : 0)
            radius: Theme.row(16)
            clip: true
            color: open ? Theme.card : hover.hovered ? Theme.card : "transparent"
            Glide on height {}
            Item {
                width: parent.width
                height: 46
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.wide = row.open ? "" : row.modelData }
                Image { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; visible: source != ""; source: row.it?.picture ?? ""; sourceSize: Qt.size(52, 52); asynchronous: true }
                Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; visible: !row.it?.picture; path: Icons.cog; size: 17; color: Theme.soft }
                Label { id: title; x: 52; width: Math.min(implicitWidth, 300); anchors.verticalCenter: parent.verticalCenter; text: row.it?.title ?? ""; strong: true; color: row.it?.mine ? Theme.ink : Theme.soft }
                Label { anchors { left: title.right; leftMargin: 10; verticalCenter: parent.verticalCenter } visible: (row.it?.pids.length ?? 0) > 1; text: row.it?.pids.length ?? ""; size: 12; color: Theme.soft }
                DotBar { x: 470; anchors.verticalCenter: parent.verticalCenter; columns: 16; rows: 2; pitch: 6; dot: 4; value: root.by === 1 ? (row.it?.memory ?? 0) / (Load.now?.room ?? 1) : (row.it?.cpu ?? 0) / 100; last: Theme.second }
                Label { x: 580; width: 60; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: (row.it?.cpu ?? 0).toFixed(1) + "%"; strong: root.by === 0 }
                Label { x: 660; width: 90; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Load.size(row.it?.memory ?? 0); strong: root.by === 1 }
                Pick {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    visible: row.ours && (hover.hovered || row.open || row.modelData in Load.asked)
                    bad: true
                    readonly property bool stuck: Load.now !== null && Load.stuck(row.modelData)
                    text: stuck ? "Force quit" : row.modelData in Load.asked ? "Closing" : "End"
                    onTapped: Load.end(stuck ? row.it.all : [row.modelData], row.it.title)
                }
            }
            Column {
                id: parts
                y: 46
                width: parent.width
                visible: row.open
                Repeater {
                    model: ScriptModel { values: row.open ? row.it?.parts ?? [] : []; objectProp: "key" }
                    Item {
                        id: part
                        required property var modelData
                        readonly property var it: row.it?.parts.find(p => p.key === modelData.key) ?? modelData
                        width: parts.width
                        height: 34
                        Label { x: 52; width: 300; anchors.verticalCenter: parent.verticalCenter; text: part.it.name; size: 13 }
                        Label { x: 470; anchors.verticalCenter: parent.verticalCenter; text: part.it.key.split(":")[0]; size: 12; color: Theme.soft }
                        Label { x: 580; width: 60; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: part.it.cpu.toFixed(1) + "%"; size: 13 }
                        Label { x: 660; width: 90; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Load.size(part.it.memory); size: 13 }
                        Button { visible: row.ours && (row.it?.parts.length ?? 0) > 1; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } size: 26; icon: Icons.close; onTapped: Load.end([part.it.key], part.it.name) }
                    }
                }
            }
        }
    }
}
