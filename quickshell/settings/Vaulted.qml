pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    property string asking: ""       // the one whose password is typed
    Component.onCompleted: Vaults.refresh()
    Timer { running: true; interval: 5000; repeat: true; onTriggered: Vaults.refresh() }
    Group {
        visible: Vaults.list.length > 0
        Repeater {
            model: ScriptModel { values: Vaults.list; objectProp: "name" }
            Column {
                id: one
                required property var modelData
                readonly property var it: Vaults.list.find(v => v.name === modelData.name) ?? modelData
                readonly property string wrong: Vaults.problem[it.name] ?? ""
                width: parent?.width ?? 0
                spacing: 4
                Connections { target: Vaults; function onListChanged(): void { if (one.it.open && root.asking === one.it.name) root.asking = ""; } }
                Line {
                    name: one.it.name
                    Label { anchors.verticalCenter: parent.verticalCenter; text: Vaults.busy[one.it.name] ? "Working" : one.wrong || (one.it.open ? "Unlocked" : ""); size: 13; color: one.wrong ? Theme.alert : Theme.soft }
                    Pick { visible: one.it.open; anchors.verticalCenter: parent.verticalCenter; text: "Open"; icon.name: Icons.folder; onClicked: Files.show(Vaults.shown + "/" + one.it.name, []) }
                    Pick { anchors.verticalCenter: parent.verticalCenter; text: one.it.open ? "Lock" : "Unlock"; icon.name: Icons.lock; on: root.asking === one.it.name; onClicked: if (one.it.open) Vaults.shut(one.it.name); else { root.asking = root.asking === one.it.name ? "" : one.it.name; if (root.asking) word.focusIt(); } }
                }
                Secret { id: word; visible: root.asking === one.it.name && !one.it.open; width: parent.width; placeholderText: "Password"; onVisibleChanged: if (visible) focusIt(); onGiven: text => Vaults.open(one.it.name, text) }
            }
        }
        Line { name: "Auto-lock"; Choice { setting: "vaultIdle"; values: [{ text: "Never", value: 0 }, { text: "15 min", value: 15 }, { text: "1 hour", value: 60 }] } }
    }
    Group {
        title: "New folder"
        gap: 8
        Field { id: name; width: parent.width; placeholderText: "Name"; onAccepted: first.focusIt() }
        Secret { id: first; width: parent.width; placeholderText: "Password"; onGiven: text => { root.wanted = text; again.focusIt(); } }
        Secret { id: again; width: parent.width; visible: root.wanted !== ""; placeholderText: "Confirm password"; onVisibleChanged: if (visible) focusIt(); onGiven: text => root.make(text) }
        Label { x: 0; width: parent.width; wrapMode: Text.Wrap; size: 13; color: root.wrong ? Theme.alert : Theme.soft; text: root.wrong || "A lost password can't be recovered." }
    }
    property string wanted: ""
    property string wrong: ""
    function make(text: string): void {
        const called = name.text.trim();
        wrong = !Vaults.fine(called) ? "Invalid name" : Vaults.list.some(v => v.name === called) ? "Name already in use" : text !== wanted ? "Passwords don't match" : "";
        wanted = "";
        if (wrong) return first.focusIt();
        Vaults.make(called, text);
        name.text = "";
    }
}
