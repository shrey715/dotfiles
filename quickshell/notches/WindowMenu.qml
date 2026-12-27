pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// What can be done with the window you are in. It remembers which one that was when it opened.
Column {
    id: root
    property var window: null
    property bool barred: false      // it has our title bar, and what has a button there isn't here
    function shown(button: string): bool { return !barred || !Prefs.now.tbButtons.includes(button); }
    signal done
    readonly property var info: window?.lastIpcObject ?? ({})
    spacing: 6
    width: 272

    Component.onCompleted: { window = Hyprland.activeToplevel; Hyprland.refreshToplevels(); }

    function act(what: string): void {
        if (window) Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.window.${what.replace("$", `window = "address:0x${window.address.replace(/^0x/, "")}"`)}`]);
    }

    function lua(what: string): void { Quickshell.execDetached(["hyprctl", "eval", `require("windows").${what}()`]); }

    Row {
        height: 44
        spacing: 12
        leftPadding: 10
        IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: 32; source: Apps.icon(root.info.class ?? "") }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: Apps.entry(root.info.class ?? "")?.name || root.info.class || "Window"; strong: true; width: 200 }
            Label { text: root.window?.title ?? ""; size: 12; color: Theme.soft; width: 200 }
        }
    }
    Menu {
        onRan: root.done()
        rows: [
            root.info.floating && { icon: Icons.above, text: "Keep above", key: "Super Home", on: root.info.pinned ?? false, run: () => root.lua("above") },
            root.info.floating && { icon: Icons.below, text: "Keep below", key: "Super End", on: (root.info.tags ?? []).includes("below"), run: () => root.lua("below") },
            root.info.floating && "line",
            root.info.floating && { icon: Icons.window, text: "Toggle title bar", run: () => root.lua("bar") },
            { icon: Icons.cog, text: "Window rules", run: () => { const c = root.info.class; if (!Prefs.now.rules.some(r => r.app === c)) Prefs.rule(c, Apps.entry(c)?.name || c, { keep: true }); Prefs.ruleOf = c; Prefs.visit("Window rules"); } },
            "line"
        ]
    }
    Label { leftPadding: 12; text: "Move to workspace"; size: 12; color: Theme.soft }
    Flow {
        x: 10
        width: parent.width - 20
        spacing: 6
        Repeater {
            model: Hyprland.workspaces.values.filter(w => !w.name.startsWith("special"))
            Rectangle {
                id: space
                required property HyprlandWorkspace modelData
                readonly property bool here: modelData.name === root.info.workspace?.name
                width: 34
                height: 34
                radius: here ? 17 : 11
                color: here ? Theme.accent : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Label { anchors.centerIn: parent; text: space.modelData.name; size: 13; strong: true; color: space.here ? Theme.ground : Theme.ink }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { Ui.close(); root.done(); if (!space.here) root.act(`move({ workspace = ${space.modelData.name}, follow = false, $ })`); } }
            }
        }
    }
    Menu {
        onRan: root.done()
        rows: [
            "line",
            root.shown("close") && { icon: Icons.close, text: "Close", key: "Alt F4", run: () => root.act("close({ $ })") },
            { icon: Icons.power, text: "Force quit", bad: true, run: () => root.act("kill({ $ })") }
        ]
    }
}
