pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    property string open: ""
    readonly property var acts: [{ k: "", t: "None" }, { k: "overview", t: "All workspaces" }, { k: "windows", t: "Current workspace" }, { k: "launcher", t: "Launcher" }, { k: "hub", t: "Notifications" }, { k: "control", t: "Control panel" }, { k: "clips", t: "Clipboard" }, { k: "next", t: "Next workspace" }, { k: "previous", t: "Previous workspace" }, { k: "desktop", t: "Empty workspace" }, { k: "free", t: "Toggle floating" }, { k: "maximize", t: "Maximize" }, { k: "minimize", t: "Minimize" }, { k: "fullscreen", t: "Fullscreen" }, { k: "close", t: "Close window" }, { k: "screenshot", t: "Screenshot" }, { k: "play", t: "Play or pause" }, { k: "song", t: "Next track" }, { k: "mute", t: "Mute" }, { k: "lock", t: "Lock" }, { k: "settings", t: "Settings" }]
    readonly property var usual: ({ "3 side": "move", "3 up": "overview", "3 down": "windows" })

    component Job: Entry {
        id: job
        property string key
        property string now
        property bool moves: false       // may also follow the fingers
        signal picked(act: string)
        width: root.width
        open: root.open === key
        onTapped: root.open = open ? "" : key
        note: now === "move" ? "Switch workspace" : !now ? "" : root.acts.find(a => a.k === now)?.t ?? ""
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: [...(job.moves ? [{ k: "move", t: "Switch workspace" }] : []), ...root.acts]
                Pick { required property var modelData; text: modelData.t; on: job.now === modelData.k; onClicked: job.picked(modelData.k) }
            }
        }
    }
    Column {
        width: parent.width
        spacing: 6
        Title { x: 0; height: 28; text: "Touchpad"; color: Theme.soft }
        Repeater {
            model: [["3 side", "Three-finger swipe, horizontal"], ["3 up", "Three-finger swipe up"], ["3 down", "Three-finger swipe down"], ["3 pinchin", "Three-finger pinch in"], ["3 pinchout", "Three-finger pinch out"], ["4 side", "Four-finger swipe, horizontal"], ["4 up", "Four-finger swipe up"], ["4 down", "Four-finger swipe down"], ["4 pinchin", "Four-finger pinch in"], ["4 pinchout", "Four-finger pinch out"]]
            Job {
                required property var modelData
                key: modelData[0]
                name: modelData[1]
                icon: Icons.hand
                moves: key.endsWith("side")
                now: Prefs.now.gestures[key] ?? root.usual[key] ?? ""
                onPicked: act => { const next = Object.assign({}, Prefs.now.gestures); if (act === (root.usual[key] ?? "")) delete next[key]; else next[key] = act; Prefs.set("gestures", next); }
            }
        }
    }
    Column {
        width: parent.width
        spacing: 6
        Title { x: 0; height: 28; text: "Mouse side buttons"; color: Theme.soft }
        Repeater {
            model: [["275", "Back"], ["276", "Forward"], ["277", "Extra button"]]
            Job {
                required property var modelData
                key: "b" + modelData[0]
                name: modelData[1]
                icon: Icons.arrow
                now: Prefs.now.buttons[modelData[0]] ?? ""
                onPicked: act => { const next = Object.assign({}, Prefs.now.buttons); if (act) next[modelData[0]] = act; else delete next[modelData[0]]; Prefs.set("buttons", next); }
            }
        }
    }
}
