pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.parts
import qs.services

// Right click on an app: its windows, what it can do by itself, and its place in the dock.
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
                color: here ? Theme.ink : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Label { anchors.centerIn: parent; text: space.modelData.name; size: 13; strong: true; color: space.here ? Theme.ground : Theme.ink }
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
