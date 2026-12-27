pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs
import qs.parts
import qs.services

// A mouse or touchpad with settings of its own, on top of those for all.
Column {
    id: root
    spacing: 6
    property var list: []
    property string open: ""
    width: parent?.width ?? 0
    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        // Some report a keyboard or a second mouse that is never used.
        stdout: StdioCollector { onStreamFinished: { try { const all = JSON.parse(text).mice.map(m => m.name); root.list = all.filter(n => !/keyboard|consumer|system-control/.test(n) && !(n.endsWith("-mouse") && all.includes(n.replace(/-mouse$/, "-touchpad")))); } catch (e) {} } }
    }
    function title(name: string): string { return name.endsWith("touchpad") ? "Touchpad" : name.replace(/-mouse$/, "").split("-").map(w => w.replace(/^./, c => c.toUpperCase())).join(" "); }
    Repeater {
        model: root.list
        Entry {
            id: one
            required property string modelData
            readonly property var d: Prefs.now.devices[modelData] ?? ({})
            function put(key: string, value: var): void { const mine = Object.assign({}, d); if (value === undefined) delete mine[key]; else mine[key] = value; const next = Object.assign({}, Prefs.now.devices); if (Object.keys(mine).length) next[modelData] = mine; else delete next[modelData]; Prefs.set("devices", next); }
            component Two: Line { id: two; property string key; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Default"; on: !(two.key in one.d); onTapped: one.put(two.key, undefined) } Pick { anchors.verticalCenter: parent.verticalCenter; text: "On"; on: one.d[two.key] === true; onTapped: one.put(two.key, true) } Pick { anchors.verticalCenter: parent.verticalCenter; text: "Off"; on: one.d[two.key] === false; onTapped: one.put(two.key, false) } }
            width: root.width
            name: root.title(modelData)
            icon: Icons.arrow
            note: Object.keys(d).length ? "Custom" : ""
            open: root.open === modelData
            onTapped: root.open = open ? "" : modelData
            Column {
                width: parent.width
                spacing: 4
                Slider { width: parent.width; icon: Icons.arrow; value: ((one.d.speed ?? Prefs.now.mouseSpeed) + 1) / 2; said: (value > 0.5 ? "+" : "") + Math.round((value * 2 - 1) * 100); onMoved: value => one.put("speed", Math.abs(value - 0.5) < 0.02 ? 0 : Math.round(value * 40 - 20) / 20) }
                Line { name: "Scroll speed"; Repeater { model: [0.5, 1, 1.5, 2, 3]; Pick { required property real modelData; anchors.verticalCenter: parent.verticalCenter; text: modelData + "×"; on: one.d.scroll === modelData; onTapped: one.put("scroll", on ? undefined : modelData) } } }
                Two { name: "Natural scrolling"; key: "natural" }
                Two { name: "Left-handed"; key: "left" }
                Two { name: "Flat acceleration"; key: "steady" }
                Two { name: "Disabled"; key: "off" }
            }
        }
    }
}
