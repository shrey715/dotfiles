pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Every key, and a way to give it another. Yours go to ~/.config/hypr/shortcuts.lua, which hypr/binds.lua reads.
Column {
    id: root
    spacing: 14
    property var list: []            // { what, keys }
    property var mine: ({})          // what -> keys
    property string catching: ""
    property string problem: ""
    readonly property string file: Quickshell.env("HOME") + "/.config/desktop/shortcuts.json"

    function nice(keys: string): string { return keys.split(" + ").map(k => ({ SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift", slash: "/", Prior: "Page Up", Next: "Page Down", equal: "=", minus: "−", Print: "Print", left: "←", right: "→", up: "↑", down: "↓", grave: "\`" })[k] ?? (k.length === 1 ? k.toUpperCase() : k)).join(" + "); }
    Process {
        id: look
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const mods = [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]], seen = {};
                try { root.list = JSON.parse(text).filter(b => b.description && !b.mouse && !b.key.startsWith("XF86") && !b.key.startsWith("mouse") && !b.description.startsWith("Run ") && !seen[b.description + b.key]).map(b => ({ what: b.description, keys: [...mods.filter(([bit]) => b.modmask & bit).map(([, n]) => n), b.key].join(" + ") })); } catch (e) {}
            }
        }
    }
    FileView { id: saved; path: root.file; printErrors: false; blockLoading: true; onLoaded: { try { root.mine = JSON.parse(text()); } catch (e) {} } }
    FileView { id: out; path: Quickshell.env("HOME") + "/.config/hypr/shortcuts.lua"; printErrors: false }
    function store(next: var): void {
        mine = next;
        saved.setText(JSON.stringify(next, null, 2) + "\n");
        out.setText("-- Written by the Settings window: what, and the keys you gave it.\nreturn {\n" + Object.keys(next).map(k => `    [${Compositor.q(k)}] = ${Compositor.q(next[k])},`).join("\n") + "\n}\n");
        again.restart();
    }
    Timer { id: again; interval: 250; onTriggered: { Quickshell.execDetached(["hyprctl", "reload"]); late.restart(); } }
    Timer { id: late; interval: 700; onTriggered: look.running = true }

    // While it waits for keys Hyprland leaves all of them alone.
    function wait(id: string): void { problem = ""; catching = id; Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.submap("catch")']); catcher.forceActiveFocus(); enough.restart(); }
    function done(): void { catching = ""; enough.stop(); Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.submap("reset")']); }
    Timer { id: enough; interval: 8000; onTriggered: root.done() }
    Component.onDestruction: if (catching) done()
    Item {
        id: catcher
        onActiveFocusChanged: if (!activeFocus && root.catching) root.done()
        Keys.onPressed: event => {
            event.accepted = true;
            if ([Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Meta, Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr].includes(event.key)) return;
            const id = root.catching;
            if (event.key === Qt.Key_Escape) return root.done();
            const held = [[Qt.MetaModifier, "SUPER"], [Qt.ControlModifier, "CTRL"], [Qt.AltModifier, "ALT"], [Qt.ShiftModifier, "SHIFT"]].filter(([bit]) => event.modifiers & bit).map(([, key]) => key);
            const named = ({ [Qt.Key_Tab]: "Tab", [Qt.Key_Backtab]: "Tab", [Qt.Key_Space]: "Space", [Qt.Key_Return]: "Return", [Qt.Key_Left]: "left", [Qt.Key_Right]: "right", [Qt.Key_Up]: "up", [Qt.Key_Down]: "down", [Qt.Key_PageUp]: "Prior", [Qt.Key_PageDown]: "Next", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End", [Qt.Key_Delete]: "Delete", [Qt.Key_Insert]: "Insert", [Qt.Key_Print]: "Print", [Qt.Key_Slash]: "slash", [Qt.Key_Question]: "slash", [Qt.Key_Comma]: "comma", [Qt.Key_Period]: "period", [Qt.Key_Minus]: "minus", [Qt.Key_Equal]: "equal" })[event.key]
                ?? (event.key >= Qt.Key_F1 && event.key <= Qt.Key_F12 ? "F" + (event.key - Qt.Key_F1 + 1) : event.key >= Qt.Key_0 && event.key <= Qt.Key_9 || event.key >= Qt.Key_A && event.key <= Qt.Key_Z ? String.fromCharCode(event.key) : "");
            root.done();
            if (!named || !held.some(h => h !== "SHIFT") && !/^F\d|Print/.test(named)) { root.problem = "Requires Super, Ctrl or Alt"; return; }
            const keys = [...held, named].join(" + "), twin = root.list.find(b => b.keys.toLowerCase() === keys.toLowerCase() && b.what !== id);
            if (twin) { root.problem = root.nice(keys) + " is used by " + twin.what; return; }
            root.store(Object.assign({}, root.mine, { [id]: keys }));
        }
    }

    Row {
        width: parent.width
        spacing: 8
        Field { id: search; width: parent.width - own.width - 8; hint: "Search" }
        Pick { id: own; anchors.verticalCenter: parent.verticalCenter; text: "Commands"; icon: Icons.prompt; onTapped: Commands.shown = true }
    }
    Label { visible: text !== ""; x: 6; text: root.problem; size: 13; color: Theme.alert }
    Group {
        Repeater {
            model: ScriptModel { values: { const words = search.text.trim().toLowerCase(); return root.list.filter(b => !words || (b.what + " " + root.nice(b.keys)).toLowerCase().includes(words)); } objectProp: "what" }
            Line {
                id: bind
                required property var modelData
                readonly property bool own: modelData.what in root.mine
                name: modelData.what
                Button { visible: bind.own; anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.again; onTapped: { const next = Object.assign({}, root.mine); delete next[bind.modelData.what]; root.store(next); } }
                Pick { anchors.verticalCenter: parent.verticalCenter; on: root.catching === bind.modelData.what; text: on ? "Press shortcut" : root.nice(bind.modelData.keys); onTapped: on ? root.done() : root.wait(bind.modelData.what) }
            }
        }
    }
}
