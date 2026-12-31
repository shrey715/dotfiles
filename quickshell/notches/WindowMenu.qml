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
        if (window) Hyprland.dispatch(`hl.dsp.window.${what.replace("$", `window = "address:0x${window.address.replace(/^0x/, "")}"`)}`);
    }

    function lua(what: string): void { Quickshell.execDetached(["hyprctl", "eval", `require("windows").${what}()`]); }

    Row {
        height: 44
        spacing: 12
        leftPadding: 10
        IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: 32; source: Apps.picture(Apps.whose(root.info.class ?? "", root.info.title ?? "")?.icon || (root.info.class ?? "")) }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: Apps.whose(root.info.class ?? "", root.info.title ?? "")?.name || root.info.class || "Window"; strong: true; width: 200 }
            Label { text: root.window?.title ?? ""; size: 12; color: Theme.soft; width: 200 }
        }
    }
    Menu {
        onRan: root.done()
        rows: [
            root.info.floating && { icon: Icons.above, text: "Keep above", key: "Super P", on: root.info.pinned ?? false, run: () => root.lua("above") },
            root.info.floating && { icon: Icons.below, text: "Keep below", on: (root.info.tags ?? []).includes("below"), run: () => root.lua("below") },
            root.info.floating && "line",
            root.info.floating && { icon: Icons.window, text: "Toggle title bar", run: () => root.lua("bar") },
            { icon: Icons.cog, text: "Window rules", run: () => { const c = root.info.class; if (!Prefs.now.rules.some(r => r.app === c)) Prefs.rule(c, Apps.entry(c)?.name || c, { keep: true }); Prefs.ruleOf = c; Prefs.visit("Window rules"); } },
            "line"
        ]
    }
    // The ways to divide the screen, as hypr/edges.lua shows them while you drag. A click on a part puts the window there.
    Row {
        x: 10
        spacing: 7
        height: 38
        Repeater {
            model: [[["left", 0, 0, 1 / 2, 1], ["right", 1 / 2, 0, 1 / 2, 1]], [["wideleft", 0, 0, 2 / 3, 1], ["last", 2 / 3, 0, 1 / 3, 1]], [["first", 0, 0, 1 / 3, 1], ["wideright", 1 / 3, 0, 2 / 3, 1]], [["first", 0, 0, 1 / 3, 1], ["centre", 1 / 3, 0, 1 / 3, 1], ["last", 2 / 3, 0, 1 / 3, 1]], [["leftup", 0, 0, 1 / 2, 1 / 2], ["rightup", 1 / 2, 0, 1 / 2, 1 / 2], ["leftdown", 0, 1 / 2, 1 / 2, 1 / 2], ["rightdown", 1 / 2, 1 / 2, 1 / 2, 1 / 2]]]
            Item {
                id: way
                required property var modelData
                width: (root.width - 20 - 28) / 5
                height: 30
                Repeater {
                    model: way.modelData
                    Rectangle {
                        id: bit
                        required property var modelData
                        x: modelData[1] * way.width + 1; y: modelData[2] * way.height + 1
                        width: modelData[3] * way.width - 2; height: modelData[4] * way.height - 2
                        radius: 4
                        color: aim.hovered ? Theme.accent : Theme.raised
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        HoverHandler { id: aim; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { const at = root.window?.address.replace(/^0x/, ""); Ui.close(); root.done(); if (at) Quickshell.execDetached(["hyprctl", "eval", `require("windows").into("0x${at}", "${bit.modelData[0]}", { ${way.modelData.map(w => `"${w[0]}"`).join(", ")} })`]); } }
                    }
                }
            }
        }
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
                Label { anchors.centerIn: parent; text: space.modelData.name; size: 13; strong: true; color: space.here ? Theme.upon : Theme.ink }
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
