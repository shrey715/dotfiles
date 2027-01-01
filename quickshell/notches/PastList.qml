pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// What came in the last 24 hours. A row folds out to all it said.
ListView {
    id: root
    property string wide: ""            // the one that is folded out
    readonly property var rows: {
        const out = [], today = new Date().toDateString();
        let last = "";
        for (const p of Past.list) {
            const head = new Date(p.at).toDateString() === today ? "Today" : "Yesterday";
            if (head !== last) out.push({ id: "head:" + head, head });
            last = head;
            out.push(p);
        }
        return out;
    }
    Free { view: root }
    clip: true
    spacing: 2
    rebound: Settle {}
    model: ScriptModel { values: root.rows; objectProp: "id" }
    remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(140) } }
    displaced: Transition { NumberAnimation { property: "y"; duration: Theme.t(240); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Theme.t(100) } }
    delegate: Rectangle {
        id: row
        required property var modelData
        readonly property var it: Past.list.find(p => p.id === modelData.id) ?? modelData
        readonly property bool open: root.wide === modelData.id
        width: root.width
        height: it.head ? 30 : Math.max(38, words.height) + 20 + (open ? 38 : 0)
        radius: Theme.row(18)
        color: it.head ? "transparent" : open ? Theme.card : hover.hovered ? Qt.alpha(Theme.raised, 0.55) : "transparent"
        clip: true
        Hover on color {}
        Glide on height { enabled: !row.it.head }
        HoverHandler { id: hover; enabled: !row.it.head }
        Label { visible: !!row.it.head; x: 8; anchors { bottom: parent.bottom; bottomMargin: 6 } text: row.it.head ?? ""; size: 12; strong: true; color: Theme.soft }
        Press { visible: !row.it.head; round: row.radius; text: [row.it.app, row.it.title, row.it.body].filter(Boolean).join(", "); onClicked: root.wide = row.open ? "" : row.modelData.id }
        Item {
            visible: !row.it.head
            x: 8; y: 10
            width: 34; height: 34
            readonly property string picture: row.it.head ? "" : Past.picture(row.it)
            Image { anchors.fill: parent; source: parent.picture; sourceSize: Qt.size(68, 68); asynchronous: true }
            Rectangle { anchors.fill: parent; visible: !parent.picture; radius: Theme.r(11); color: row.it.urgent ? Theme.alert : Theme.raised; Icon { anchors.centerIn: parent; path: Icons.bell; size: 16; color: row.it.urgent ? Theme.over(Theme.alert) : Theme.soft } }
        }
        Column {
            id: words
            visible: !row.it.head
            x: 54; y: 10
            width: parent.width - x - 12
            spacing: 2
            Item {
                width: parent.width
                height: 16
                Label { width: parent.width - when.width - 10; text: row.it.app ?? ""; size: 12; color: row.it.urgent ? Theme.alert : Theme.soft; value: false }
                Label { id: when; anchors.right: parent.right; text: row.it.at ? Prefs.clock(new Date(row.it.at)) : ""; size: 12; color: Theme.soft; value: true }
            }
            Label { width: parent.width; visible: text !== ""; text: row.it.title ?? ""; size: 14; strong: true; value: false; wrapMode: row.open ? Text.Wrap : Text.NoWrap; maximumLineCount: row.open ? 6 : 1 }
            Label { width: parent.width; visible: text !== ""; text: row.open ? row.it.body ?? "" : (row.it.body ?? "").replace(/\s+/g, " "); size: 13; color: Qt.alpha(Theme.ink, 0.85); value: false; wrapMode: row.open ? Text.Wrap : Text.NoWrap; maximumLineCount: row.open ? 20 : 1 }
        }
        Row {
            x: 54; y: words.y + words.height + 8
            spacing: 6
            visible: row.open
            readonly property var entry: row.it.head ? null : Past.entry(row.it)
            Pick { visible: parent.entry !== null; implicitHeight: 28; text: "Open app"; onClicked: { const e = parent.entry, w = ToplevelManager.toplevels.values.find(w => Apps.owner(w) === e); Ui.close(); if (w) Tasks.show(w); else Launch.entry(e, null); } }
            Pick { implicitHeight: 28; text: "Copy"; onClicked: { Quickshell.execDetached(["wl-copy", "--", [row.it.title, row.it.body].filter(Boolean).join("\n")]); Ui.show({ kind: "words", icon: Icons.clip, text: "Copied" }, 1400); } }
            Pick { implicitHeight: 28; text: "Remove"; bad: true; onClicked: Past.drop(row.modelData.id) }
        }
    }
}
