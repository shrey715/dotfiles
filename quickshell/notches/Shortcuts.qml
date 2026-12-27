pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs
import qs.parts

// Every shortcut, in groups. They are read from Hyprland, so the list is never out of date.
Rectangle {
    id: root
    property var columns: []         // of groups: { name, rows: [{ what, ways: [[key]] }] }
    readonly property int wide: 396
    width: columns.length * wide + 36
    height: inner.height + 40
    radius: Theme.round
    color: Theme.card

    // The first one that fits. What fits nowhere is about windows.
    readonly property var kinds: [
        { name: "Custom", test: /^Run / },
        { name: "Screen", test: /^(Screenshot|Zoom|Reset zoom)/ },
        { name: "Session", test: /^(Lock|Log out.*|System monitor|Power menu|Keyboard shortcuts|Settings|Commands)$/ },
        { name: "Workspaces", test: /workspace|desktop|cratchpad|^Move to/i },
        { name: "Open", test: /^(Terminal|Files|Browser|App launcher|Notification|Control panel|Clipboard)/ },
        { name: "Windows", test: /./ }
    ]
    readonly property var order: ["Open", "Session", "Windows", "Workspaces", "Screen", "Custom"]
    // Two ways to the same thing share a row.
    readonly property var same: ({ "Close window (alternative)": "Close window", "Search": "App launcher", "Launcher": "App launcher", "Overview": "Workspace overview", "Toggle maximize": "Maximize", "New terminal": "Terminal", "Move to next workspace": "Move to next", "Move to previous workspace": "Move to previous", "Command launcher": "App launcher" })
    readonly property var names: ({ "mouse:272": "drag", "mouse:273": "right drag", mouse_down: "wheel ↓", mouse_up: "wheel ↑", slash: "/", equal: "=", minus: "−", left: "←", right: "→", up: "↑", down: "↓", Prior: "Page Up", Next: "Page Down", Escape: "Esc" })

    function sort(all: var): void {
        const rows = {};
        for (const b of all) {
            if (!b.description || b.key.startsWith("XF86") || b.key.startsWith("switch:")) continue;
            // One line for each family is enough.
            if (/(Workspace|to workspace) ([2-9]|10)$/.test(b.description) || /^(Focus|Move window|Into or out of tabs) (right|up|down)$/.test(b.description)) continue;
            const keys = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]].filter(([bit]) => b.modmask & bit).map(([, name]) => name);
            let what = b.description, last = names[b.key] ?? (b.key.length === 1 ? b.key.toUpperCase() : b.key);
            if (/ 1$/.test(what)) { what = what.replace(/ 1$/, " 1–10"); last = "1 … 0"; }
            if (/^(Focus|Move window|Into or out of tabs) left$/.test(what)) { what = what.startsWith("Focus") ? "Focus or snap" : what.replace(" left", ""); last = "arrows"; }
            what = same[what] ?? what;
            if (/^super_l$/i.test(b.key)) { keys.length = 0; last = "Super"; }
            if (!rows[what]) rows[what] = { what, ways: [] };
            rows[what].ways.push([...keys, last]);
        }
        const groups = order.map(name => ({ name, rows: Object.values(rows).filter(r => kinds.find(k => k.test.test(r.what)).name === name) })).filter(g => g.rows.length);
        // Three columns of about the same height.
        const tall = g => g.rows.reduce((n, r) => n + r.ways.length, 0) + 1.6, room = groups.reduce((n, g) => n + tall(g), 0) / 3;
        const out = [[]];
        let used = 0;
        for (const g of groups) {
            if (used && used + tall(g) / 2 > room && out.length < 3) { out.push([]); used = 0; }
            out[out.length - 1].push(g);
            used += tall(g);
        }
        columns = out;
    }
    Process {
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { root.sort(JSON.parse(text)); } catch (e) { console.warn("binds:", e.message); } } }
    }

    Row {
        id: inner
        x: 18
        y: 20
        opacity: root.columns.length ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Repeater {
            model: root.columns
            Column {
                id: column
                required property var modelData
                width: root.wide
                spacing: 18
                Repeater {
                    model: column.modelData
                    Column {
                        id: group
                        required property var modelData
                        x: 14
                        width: root.wide - 28
                        Title { height: 32; text: group.modelData.name; color: Theme.soft }
                        Repeater {
                            model: group.modelData.rows
                            Item {
                                id: line
                                required property var modelData
                                width: group.width
                                height: ways.height
                                Label { y: 6; width: parent.width - ways.width - 14; text: line.modelData.what; size: 13 }
                                Column {
                                    id: ways
                                    anchors.right: parent.right
                                    Repeater {
                                        model: line.modelData.ways
                                        Row {
                                            id: way
                                            required property var modelData
                                            anchors.right: parent.right
                                            height: 30
                                            spacing: 4
                                            Repeater {
                                                model: way.modelData
                                                Rectangle {
                                                    id: cap
                                                    required property string modelData
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: Math.max(24, name.implicitWidth + 14)
                                                    height: 24
                                                    radius: 8
                                                    color: Theme.raised
                                                    Label { id: name; anchors.centerIn: parent; text: cap.modelData; value: true; size: 12; strong: true }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
