pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs
import qs.parts
import qs.services

// What is in a folder or an archive.
Item {
    id: root
    property var sheet
    readonly property bool folder: sheet?.kind === "folder"
    readonly property bool scrolls: true
    property var rows: []
    property int count: 0
    property real weight: 0
    property bool got: false
    readonly property size wanted: got ? Qt.size(560, Math.max(120, Math.min(sheet.most.height, 460, rows.length * 38 + 12))) : Qt.size(0, 0)
    readonly property string said: got ? count + (count === 1 ? " item" : " items") + (folder && weight ? "  ·  " + (weight >= 1e6 ? Disks.words(weight) : Math.ceil(weight / 1000) + " KB") : "") : ""
    function key(event: var): void { list.flick(0, ({ [Qt.Key_Down]: -1000, [Qt.Key_Up]: 1000, [Qt.Key_PageDown]: -3000, [Qt.Key_PageUp]: 3000 })[event.key] ?? 0); }
    onSheetChanged: Qt.callLater(() => { look.running = true; if (folder) weigh.running = true; })   // once the commands know the file
    Process {
        id: look
        command: root.folder ? ["find", root.sheet.of + "/", "-mindepth", "1", "-maxdepth", "1", "!", "-name", ".*", "-printf", "%Y\\t%s\\t%f\\n"]
            : ["sh", "-c", 'case $1 in *.tar.*|*.tgz|*.txz|*.tbz2) tar -tvf "$1" --quoting-style=literal 2> /dev/null | awk \'{d=substr($1,1,1)=="d"?"d":"f"; s=$3; sub(/^([^ ]+ +){5}/,""); print d"\\t"s"\\t"$0}\' | head -n 2000; exit ;; esac; 7z l -ba -slt -- "$1" 2> /dev/null | awk -F" = " \'/^Path/{p=substr($0,8)} /^Size/{s=$2} /^(Folder|Attributes)/{d=($2 ~ /^(\\+|D)/)?"d":"f"} /^$/{if(p!="")print d"\\t"s"\\t"p; p="";s=0;d="f"} END{if(p!="")print d"\\t"s"\\t"p}\' | head -n 2000', "inside", root.sheet?.of ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text.split("\n").filter(Boolean).map(l => { const [kind, size, ...name] = l.split("\t"); return { dir: kind === "d", size: Number(size) || 0, name: name.join("\t") }; });
                all.sort((a, b) => b.dir - a.dir || a.name.localeCompare(b.name, undefined, { numeric: true, sensitivity: "base" }));
                root.count = all.length;
                root.rows = all.slice(0, 500);
                root.got = true;
            }
        }
    }
    Process { id: weigh; command: ["timeout", "4", "du", "-sb", "--", root.sheet?.of ?? ""]; stdout: StdioCollector { onStreamFinished: root.weight = Number(text.split("\t")[0]) || 0 } }
    Label { anchors.centerIn: parent; visible: root.got && !root.rows.length; text: "Empty"; color: Theme.soft }
    ListView {
        id: list
        Free { view: list }
        anchors { fill: parent; margins: 6 }
        clip: true
        rebound: Settle {}
        model: root.rows
        delegate: Item {
            id: row
            required property var modelData
            width: ListView.view.width
            height: 38
            Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 17; path: row.modelData.dir ? Icons.folder : Icons.page; color: row.modelData.dir ? Theme.ink : Theme.soft }
            Label { x: 40; width: parent.width - 140; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; elide: Text.ElideMiddle }
            Label { visible: !row.modelData.dir; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: row.modelData.size >= 1e6 ? Disks.words(row.modelData.size) : Math.ceil(row.modelData.size / 1000) + " KB"; size: 12; color: Theme.soft }
        }
    }
}
