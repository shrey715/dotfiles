pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Quickshell
import qs
import qs.parts
import qs.services

// Several names at once, with what they become beside them
Sheet {
    id: root
    property var files: []
    title: "Rename " + files.length + " items"
    note: "Endings stay as they are"
    yes: "Rename"
    onAccepted: run()
    wide: 620
    property int way: 0                         // replace, number, letters
    property int letters: 0
    function open(list: var): void { files = list; from.text = into.text = ""; pattern.text = "Name ###"; way = 0; on = true; from.forceActiveFocus(); }
    function next(name: string, dir: bool, i: int): string {
        const cut = dir ? name.length : name.replace(/(\.tar)?\.[^.]+$/, "").length || name.length, base = name.slice(0, cut), end = name.slice(cut);
        if (way === 0) return from.text ? base.split(from.text).join(into.text) + end : name;
        if (way === 1) { const m = /#+/.exec(pattern.text), n = String((Number(first.text) || 1) + i); return (m ? pattern.text.replace(m[0], n.padStart(m[0].length, "0")) : pattern.text + " " + n) + end; }
        return (letters === 0 ? base.toLowerCase() : letters === 1 ? base.toUpperCase() : base.replace(/(^|[\s_-])(\p{L})/gu, (_, a, b) => a + b.toUpperCase())) + end;
    }
    readonly property var names: files.map((f, i) => next(f.name, f.dir, i))
    readonly property bool twice: new Set(names.map((n, i) => files[i].path.slice(0, -files[i].name.length) + n)).size < names.length
    good: !twice && names.every(n => n.trim() && !n.includes("/")) && names.some((n, i) => n !== files[i].name)
    function run(): void { if (!good) return; Jobs.rename(files.map((f, i) => [f.path, f.path.slice(0, -f.name.length) + names[i]]).filter(([a, b]) => a !== b)); close(); }
    Tabs { width: parent.width; names: ["Replace", "Number", "Letters"]; current: root.way; onPicked: index => root.way = index }
    Row { visible: root.way === 0; width: parent.width; spacing: 10; Field { id: from; width: (parent.width - 10) / 2; placeholderText: "Find"; onAccepted: root.body.accept() } Field { id: into; width: (parent.width - 10) / 2; placeholderText: "Replace with"; onAccepted: root.body.accept() } }
    Row { visible: root.way === 1; width: parent.width; spacing: 10; Field { id: pattern; width: parent.width - 130; placeholderText: "Name ###"; onAccepted: root.body.accept() } Field { id: first; width: 120; text: "1"; placeholderText: "First number"; onAccepted: root.body.accept() } }
    Row { visible: root.way === 2; spacing: 6; Repeater { model: ["lower case", "UPPER CASE", "First Letters"]; Pick { required property string modelData; required property int index; text: modelData; on: root.letters === index; onClicked: root.letters = index } } }
    Rectangle {
        width: parent.width
        height: Math.min(300, root.files.length * 30) + 12
        radius: Theme.row(16)
        color: Theme.ground
        ListView {
            id: page
            Free { view: page }
            T.ScrollBar.vertical: Rail {}
            x: 14; y: 6
            width: parent.width - 28
            height: parent.height - 12
            clip: true
            rebound: Settle {}
            model: root.files.length
            delegate: Item {
                id: one
                required property int index
                readonly property string old: root.files[index]?.name ?? ""
                readonly property string fresh: root.names[index] ?? ""
                width: ListView.view.width
                height: 30
                Label { width: parent.width / 2 - 20; anchors.verticalCenter: parent.verticalCenter; value: false; text: one.old; elide: Text.ElideMiddle; size: 13; color: Theme.soft }
                Icon { x: parent.width / 2 - 14; anchors.verticalCenter: parent.verticalCenter; path: Icons.more; size: 12; color: Theme.soft }
                Label { x: parent.width / 2 + 6; width: parent.width / 2 - 6; anchors.verticalCenter: parent.verticalCenter; value: false; text: one.fresh; elide: Text.ElideMiddle; size: 13; strong: one.fresh !== one.old }
            }
        }
    }
    corner: Label { height: 34; verticalAlignment: Text.AlignVCenter; text: root.twice ? "Two would have the same name" : ""; size: 13; color: Theme.alert }
}
