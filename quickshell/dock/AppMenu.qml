pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.parts
import qs.services

// Right click on an app: what it downloads, its windows, what it can do by itself, and its place in the dock.
Column {
    id: root
    property var entry
    property var windows: []
    signal done
    readonly property bool pinned: Order.apps.includes(entry?.id)
    readonly property var player: Tasks.player(entry)
    readonly property var latest: windows.find(w => w.activated) ?? windows[0] ?? null
    width: 272
    spacing: 4

    readonly property var loads: Prefs.now.dockFetch ? Fetching.of(entry).filter(f => f.id) : []
    function rest(f: var): string { const s = f.speed ? Math.round((f.total - f.size) / f.speed) : 0; return s >= 3600 ? Math.floor(s / 3600) + " h " + Math.floor(s / 60) % 60 + " min" : s >= 60 ? Math.floor(s / 60) + " min" : s + " s"; }
    Label { visible: root.loads.length > 0; x: 12; height: 24; verticalAlignment: Text.AlignVCenter; text: root.loads.length > 1 ? root.loads.length + " downloads" : "Download"; size: 12; color: Theme.soft }
    Repeater {
        model: ScriptModel { values: root.loads.slice(0, 5); objectProp: "id" }
        Item {
            id: load
            required property var modelData
            readonly property bool known: modelData.total > 0
            width: root.width
            height: 52
            Column {
                anchors { left: parent.left; leftMargin: 12; right: deeds.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 3
                Label { width: parent.width; text: load.modelData.name || "Download"; size: 13; elide: Text.ElideMiddle }
                Label {
                    width: parent.width
                    size: 12
                    color: Theme.soft
                    text: [load.known ? Math.floor(load.modelData.size / load.modelData.total * 100) + "%" : Disks.words(load.modelData.size), load.modelData.paused ? "Paused" : load.modelData.speed ? (load.modelData.speed / 1e6).toFixed(1) + " MB/s" : "", load.known && load.modelData.speed ? root.rest(load.modelData) : ""].filter(Boolean).join(" · ")
                }
            }
            Row {
                id: deeds
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 5
                Button { visible: (load.modelData.can & 2) > 0; size: 30; icon.name: load.modelData.paused ? Icons.play : Icons.pause; filled: true; onClicked: Fetching.tell(load.modelData.paused ? "resume" : "pause", load.modelData) }
                Button { visible: (load.modelData.can & 1) > 0; size: 30; icon.name: Icons.close; onClicked: Fetching.tell("cancel", load.modelData) }
            }
        }
    }
    Rows { visible: root.loads.length > 0; rows: ["line"] }

    component Rows: Menu { width: root.width; onRan: root.done() }
    Label { visible: root.windows.length > 0; x: 12; height: 24; verticalAlignment: Text.AlignVCenter; text: root.windows.length > 1 ? root.windows.length + " windows" : "Window"; size: 12; color: Theme.soft }
    Rows {
        rows: root.windows.slice(0, 8).map(w => ({ icon: Tasks.away(w) ? Icons.even : Icons.window, text: w.title || root.entry.name, on: w.activated, run: () => Tasks.show(w) }))
    }
    Flow {
        visible: root.latest !== null
        x: 10
        width: parent.width - 20
        spacing: 5
        Label { height: 32; verticalAlignment: Text.AlignVCenter; text: "Move to workspace"; size: 12; color: Theme.soft; rightPadding: 4 }
        Repeater {
            model: Hyprland.workspaces.values.filter(w => !w.name.startsWith("special"))
            Rectangle {
                id: space
                required property HyprlandWorkspace modelData
                readonly property bool here: Tasks.of(root.latest)?.workspace === modelData
                width: 32
                height: 32
                radius: here ? 16 : 11
                color: here ? Theme.accent : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Label { anchors.centerIn: parent; text: space.modelData.name; size: 13; strong: true; color: space.here ? Theme.upon : Theme.ink }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { Tasks.send(root.latest, space.modelData.name); root.done(); } }
            }
        }
    }
    Rows {
        rows: [
            root.windows.length > 0 && "line",
            root.player !== null && { icon: root.player.isPlaying ? Icons.pause : Icons.play, text: root.player.isPlaying ? "Pause" : "Play", run: () => root.player.togglePlaying() },
            root.player !== null && { icon: Icons.next, text: "Next track", run: () => root.player.next() },
            root.player !== null && "line",
            { icon: Icons.plus, text: root.windows.length ? "New window" : "Open", run: () => Launch.entry(root.entry, null) },
            // An app often lists its own "new window" too.
            ...(root.entry?.actions ?? []).filter(a => !/^(open a )?new (empty )?window$/i.test(a.name)).slice(0, 8).map(a => ({ icon: Icons.more, text: a.name, run: () => Launch.entry(root.entry, a) })),
            "line",
            { icon: Icons.pin, text: root.pinned ? "Unpin" : "Pin to dock", run: () => root.pinned ? Order.unpin(root.entry.id) : Order.pin(root.entry.id, -1) },
            root.latest !== null && !Tasks.away(root.latest) && { icon: Icons.minus, text: root.windows.length > 1 ? "Minimize all" : "Minimize", run: () => { for (const w of root.windows) if (!Tasks.away(w)) Tasks.minimize(w); } },
            root.windows.length > 0 && { icon: Icons.close, text: root.windows.length > 1 ? "Close all" : "Close", bad: true, run: () => { for (const w of [...root.windows]) w.close(); } }
        ]
    }
}
