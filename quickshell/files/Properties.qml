pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// What there is to know about files, and who may do what with them
Sheet {
    id: root
    property var files: []                      // rows
    readonly property var one: files.length === 1 ? files[0] : null
    f: one
    icon: one ? "" : Icons.box
    title: one ? one.name : files.length + " items"
    note: one ? one.path.slice(0, -one.name.length - 1).replace(Prefs.home, "~") || "/" : ""
    no: "Close"
    wide: 460
    property var sum: null
    property string owner: ""
    property string kind: ""
    property int mode: 0
    property string hash: ""
    function open(list: var): void { files = list; sum = null; hash = kind = owner = ""; same.text = ""; on = true; weigh.running = false; weigh.running = true; if (one) who.running = true; }
    onGone: { weigh.running = false; check.running = false; }
    Process { id: weigh; command: ["nice", Prefs.home + "/.local/bin/desk-fm", "about", ...root.files.map(f => f.path)]; stdout: SplitParser { onRead: line => root.sum = JSON.parse(line) } }
    Process { id: who; command: ["sh", "-c", 'stat -Lc "%U %G %a" -- "$1"; file -Lb --mime-type -- "$1"', "who", root.one?.path ?? ""]; stdout: StdioCollector { onStreamFinished: { const [a, b] = text.trim().split("\n"), [u, g, m] = a.split(" "); root.owner = u + (g !== u ? ", group " + g : ""); root.mode = parseInt(m, 8) || 0; root.kind = b === "inode/directory" ? "Folder" : b ?? ""; } } }
    Process { id: put; onExited: code => { if (code) Jobs.say(Icons.lock, "Not yours to change", true); who.running = true; Jobs.changed(); } }
    Process { id: check; command: ["sha256sum", "--", root.one?.path ?? ""]; stdout: StdioCollector { onStreamFinished: root.hash = text.split(" ")[0].replace("\\", "") } }

    component Group: Rectangle { default property alias inner: rows.data; width: parent.width; height: rows.height + 24; radius: Theme.r(16); color: Theme.card; Column { id: rows; x: 14; y: 12; width: parent.width - 28; spacing: 9 } }
    component Fact: Item { id: fact; property string name; property string value; width: parent.width; height: said.height; visible: value !== ""; Label { text: fact.name; color: Theme.soft; size: 13 } Label { id: said; x: 110; width: parent.width - x; text: fact.value; value: false; size: 13; wrapMode: Text.WrapAnywhere; maximumLineCount: 3 } }
    Group {
        Fact { name: "Kind"; value: root.kind }
        Fact { name: "Size"; value: root.sum ? Files.size(root.sum.bytes) + (root.sum.bytes >= 1000 ? " (" + root.sum.bytes.toLocaleString(Qt.locale("en_US"), "f", 0) + " bytes)" : "") + (root.sum.done ? "" : " …") : " " }
        Fact { name: "On the disk"; value: root.sum ? Files.size(root.sum.room) : " " }
        Fact { name: "Inside"; value: root.sum && (root.sum.dirs > 0 || root.files.length > 1) ? root.sum.files.toLocaleString(Qt.locale("en_US"), "f", 0) + " files, " + Math.max(0, root.sum.dirs - (root.one?.dir ? 1 : 0)) + " folders" : "" }
        Fact { name: "Changed"; value: root.one?.time ? Qt.formatDateTime(new Date(root.one.time), "d MMMM yyyy, HH:mm") : "" }
    }
    Group {
        visible: root.one !== null && root.owner !== ""
        Fact { name: "Belongs to"; value: root.owner }
        Repeater {
            model: [["Owner", 6], ["Group", 3], ["Others", 0]]
            Item {
                id: part
                required property var modelData
                width: parent.width
                height: 28
                Label { anchors.verticalCenter: parent.verticalCenter; text: part.modelData[0]; color: Theme.soft; size: 13 }
                Row {
                    x: 110
                    spacing: 6
                    Repeater {
                        model: [["Read", 4], ["Write", 2], [root.one?.dir ? "Open" : "Run", 1]]
                        Rectangle {
                            id: right
                            required property var modelData
                            readonly property int bit: modelData[1] << part.modelData[1]
                            readonly property bool has: (root.mode & bit) !== 0
                            width: (part.width - 122) / 3
                            height: 28
                            radius: Theme.r(10)
                            color: has ? Theme.accent : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                            Behavior on color { ColorAnimation { duration: Theme.fast } }
                            Label { anchors.centerIn: parent; text: right.modelData[0]; size: 13; color: right.has ? Theme.ground : Theme.soft; strong: right.has }
                            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: { put.command = ["chmod", (root.mode ^ right.bit).toString(8), "--", root.one.path]; put.running = true; } }
                        }
                    }
                }
            }
        }
    }
    Group {
        visible: root.hash !== ""
        Label { width: parent.width; text: root.hash; value: true; size: 12; wrapMode: Text.WrapAnywhere; maximumLineCount: 2; TapHandler { onTapped: { Quickshell.execDetached(["wl-copy", "--", root.hash]); Jobs.say(Icons.clip, "SHA-256 copied", false); } } }
        Field { id: same; width: parent.width; code: true; hint: "Paste a SHA-256 to compare"; border.color: !text.trim() ? "transparent" : text.trim().toLowerCase() === root.hash ? "#9ede8b" : Theme.alert }
    }
    corner: Pick { height: 34; visible: root.one !== null && !root.one.dir && root.hash === ""; text: check.running ? "Calculating" : "Checksum"; onTapped: check.running = true }
}
