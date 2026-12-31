pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts

// A PDF. Each page is drawn when it comes into view.
Item {
    id: root
    property var sheet
    property int count: 0
    property size page: Qt.size(0, 0)
    readonly property bool scrolls: true
    readonly property size wanted: page.width ? Qt.size(Math.min(sheet.most.width, 860), Math.min(sheet.most.height, Math.min(sheet.most.width, 860) * page.height / page.width)) : Qt.size(0, 0)
    readonly property string said: count ? count + (count === 1 ? " page" : " pages") : ""
    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/preview-" + Quickshell.processId
    function key(event: var): void { list.flick(0, ({ [Qt.Key_Down]: -1400, [Qt.Key_Up]: 1400, [Qt.Key_PageDown]: -4200, [Qt.Key_PageUp]: 4200 })[event.key] ?? 0); if (event.key === Qt.Key_Home) list.positionViewAtBeginning(); if (event.key === Qt.Key_End) list.positionViewAtEnd(); }
    Component.onDestruction: Quickshell.execDetached(["rm", "-rf", "--", dir])
    function stop(): void { Quickshell.execDetached(["rm", "-rf", "--", dir]); }
    onSheetChanged: Qt.callLater(() => read.running = true)   // once the command knows the file
    Process {
        id: read
        command: ["pdfinfo", root.sheet?.of ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = Number(/Pages:\s+(\d+)/.exec(text)?.[1] ?? 0), s = /Page size:\s+([\d.]+) x ([\d.]+)/.exec(text), side = /Page rot:\s+(90|270)/.test(text);
                if (!n || !s) { root.sheet.kind = "other"; return; }
                root.page = side ? Qt.size(Number(s[2]), Number(s[1])) : Qt.size(Number(s[1]), Number(s[2]));
                root.count = n;
            }
        }
    }
    ListView {
        id: list
        Free { view: list }
        anchors.fill: parent
        clip: true
        spacing: 8
        cacheBuffer: 600
        rebound: Settle {}
        model: root.count
        delegate: Rectangle {
            id: leaf
            required property int index
            width: ListView.view.width
            height: width * (picture.status === Image.Ready ? picture.implicitHeight / picture.implicitWidth : root.page.height / root.page.width)
            radius: 6
            color: "#ffffff"
            Image { id: picture; anchors.fill: parent; asynchronous: true; cache: false; smooth: true; mipmap: true }
            Process {
                running: true
                command: ["sh", "-c", 'mkdir -p -- "$1" && pdftoppm -png -singlefile -f "$3" -l "$3" -scale-to-x "$4" -scale-to-y -1 -- "$2" "$1/$5-$3" && printf "%s" "$1/$5-$3.png"', "page", root.dir, root.sheet.of, String(leaf.index + 1), String(Math.round(leaf.width * 1.5)), String(root.sheet.at)]
                stdout: StdioCollector { onStreamFinished: if (text) picture.source = "file://" + text }
            }
        }
    }
}
