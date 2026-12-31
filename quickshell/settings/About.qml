pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    property var facts: []
    Process { running: true; command: [Prefs.ask, "about"]; stdout: StdioCollector { onStreamFinished: { try { root.facts = JSON.parse(text).facts; } catch (e) {} } } }
    Component.onCompleted: if (Updates.phase === "" || Updates.phase === "done") { if (!Updates.busy) Updates.clear(); Updates.look(); }
    // ---- updates

    Rectangle {
        id: card
        readonly property bool busy: Updates.busy
        readonly property bool ended: ["done", "failed"].includes(Updates.phase)
        width: root.width
        height: inner.height + 28
        radius: Theme.r(22)
        color: Theme.card
        border { width: Theme.hair; color: Theme.line }
        clip: true
        Glide on height {}

        Column {
            id: inner
            x: 18
            y: 14
            width: parent.width - 36
            spacing: 12
            Item {
                width: parent.width
                height: 40
                Icon { anchors.verticalCenter: parent.verticalCenter; path: Icons.again; size: 19 }
                Column {
                    x: 32
                    width: parent.width - x - does.width - 12
                    anchors.verticalCenter: parent.verticalCenter
                    Label { text: "Updates"; strong: true }
                    Label {
                        width: parent.width
                        size: 12
                        color: Updates.phase === "failed" ? Theme.alert : Theme.soft
                        text: ({ ask: "Waiting for your password", lists: "Checking for updates", get: "Downloading", set: "Installing", apps: "Updating Flatpak apps", done: Updates.again.length ? "Installed, restart required" : "Installed", failed: "Failed" })[Updates.phase]
                            ?? (Updates.looking && !Updates.plan ? "Checking" : !Updates.plan ? "" : !Updates.count ? "Up to date" : Updates.count + (Updates.count > 1 ? " updates" : " update") + (Updates.size ? ", " + Disks.words(Updates.size) + " to download" : ""))
                    }
                }
                Row {
                    id: does
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    visible: !card.busy
                    Pick { visible: Updates.phase !== "done"; text: "Check again"; onClicked: Updates.run(true) }
                    Pick { visible: Updates.count > 0 && Updates.phase !== "done"; text: Updates.phase === "failed" ? "Try again" : "Install"; highlighted: true; onClicked: Updates.run(false) }
                    Pick { visible: Updates.phase === "done" && Updates.again.length > 0; text: "Restart"; highlighted: true; onClicked: Ui.leave(0, "") }
                    Pick { visible: Updates.phase === "done"; text: "Done"; onClicked: { Updates.clear(); Updates.look(); } }
                }
            }
            // How far it is
            Column {
                visible: ["lists", "get", "set"].includes(Updates.phase)
                width: parent.width
                spacing: 8
                DotBar { columns: Math.floor(parent.width / pitch); rows: 2; value: Updates.part; last: Theme.second }
                Item {
                    width: parent.width
                    height: 16
                    Label { width: parent.width - 60; text: Updates.text; size: 12; color: Theme.soft }
                    Label { anchors.right: parent.right; text: Math.round(Updates.part * 100) + "%"; size: 12; color: Theme.soft }
                }
            }
            Label { visible: Updates.wrong.length > 0; width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.alert; text: Updates.wrong.join("\n") }
            // What will change, and what has
            Column {
                visible: Updates.items.length > 0 && !Updates.check
                width: parent.width
                Repeater {
                    model: Updates.items
                    Item {
                        id: row
                        required property var modelData
                        readonly property bool now: Updates.now === modelData.name
                        readonly property bool did: Updates.phase === "done" || Updates.past.includes(modelData.name)
                        // What the distribution adds to a version says nothing here, unless it is all that changed.
                        function short(v: string): string { return v.replace(/^\d+:/, "").replace(/[-+~].*$/, ""); }
                        readonly property bool same: short(modelData.old) === short(modelData.new)
                        width: parent.width
                        height: 34
                        opacity: card.busy && !now && !did ? 0.55 : 1
                        Fade on opacity {}
                        Icon { visible: row.did; anchors.verticalCenter: parent.verticalCenter; path: Icons.check; size: 14 }
                        Rectangle { visible: !row.did; x: 4; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: row.now ? Theme.second : Theme.raised }
                        Label { id: called; x: 26; width: Math.min(implicitWidth, 230); anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; size: 13; strong: row.now }
                        Label { visible: row.modelData.safe === true; anchors { left: called.right; leftMargin: 10; verticalCenter: parent.verticalCenter } text: "Security"; size: 11; color: Theme.second }
                        Label { anchors { right: much.left; rightMargin: 14; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 270); value: false; size: 12; color: Theme.soft; text: !row.modelData.old ? row.modelData.app ? row.modelData.new : "New" : row.same ? row.modelData.old + " → " + row.modelData.new : row.short(row.modelData.old) + " → " + row.short(row.modelData.new) }
                        Label { id: much; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 72; horizontalAlignment: Text.AlignRight; size: 12; color: Theme.soft; text: row.modelData.much ?? (row.modelData.size >= 1e6 ? Disks.words(row.modelData.size) : row.modelData.size ? Math.ceil(row.modelData.size / 1000) + " KB" : "") }
                    }
                }
                Label { visible: (Updates.plan?.parts ?? 0) > 0; x: 26; height: 34; verticalAlignment: Text.AlignVCenter; size: 13; color: Theme.soft; text: Updates.plan?.parts + " shared Flatpak components" }
            }
            Label { visible: (Updates.plan?.kept.length ?? 0) > 0 && !Updates.check; width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.soft; text: "Held back: " + (Updates.plan?.kept ?? []).map(k => k.name).join(", ") }
        }
    }

    Group {
        Repeater {
            model: root.facts
            Line { id: fact; required property var modelData; name: modelData[0]; Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 470); horizontalAlignment: Text.AlignRight; text: fact.modelData[1]; size: 13; color: Theme.soft } }
        }
    }
}
