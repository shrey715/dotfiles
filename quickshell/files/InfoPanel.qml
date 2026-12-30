pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// A large picture and the details of what is chosen, or of the folder
Item {
    id: root
    required property var pane
    readonly property var f: pane?.count === 1 ? pane.chosen[0] : null
    readonly property int many: pane?.count ?? 0
    property var facts: []                      // [name, value]
    property string of: ""
    onFChanged: { facts = []; soon.restart(); }
    onManyChanged: soon.restart()
    Timer { id: soon; interval: 160; onTriggered: { look.running = false; if (root.f?.path.startsWith("/") && !root.f.dir) { root.of = root.f.path; look.running = true; } } }
    Process {
        id: look
        command: ["sh", "-c", 'm=$(file -Lb --mime-type -- "$1"); echo "$m"; case $m in image/svg*) ;; image/*) timeout 3 magick identify -ping -format "%w × %h\\n" -- "$1[0]" 2>/dev/null | head -1;; video/*|audio/*) timeout 3 ffprobe -v error -show_entries stream=codec_type,width,height:format=duration:format_tags=artist,title,album -of default=nw=1 -- "file:$1" 2>/dev/null;; application/pdf) timeout 3 pdfinfo -- "$1" 2>/dev/null | grep "^Pages:";; esac', "facts", root.of]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.of !== root.f?.path) return;
                const [mime, ...rest] = text.split("\n").filter(Boolean), out = [], get = k => rest.find(l => l.startsWith(k + "="))?.slice(k.length + 1), time = Number(get("duration"));
                if (/^\d+ × \d+$/.test(rest[0] ?? "")) out.push(["Dimensions", rest[0]]);
                if (get("width")) out.push(["Dimensions", get("width") + " × " + get("height")]);
                if (time > 0) out.push(["Length", Math.floor(time / 3600) ? Math.floor(time / 3600) + ":" + String(Math.floor(time / 60) % 60).padStart(2, "0") + ":" + String(Math.floor(time) % 60).padStart(2, "0") : Math.floor(time / 60) + ":" + String(Math.floor(time) % 60).padStart(2, "0")]);
                for (const [k, n] of [["TAG:title", "Title"], ["TAG:artist", "Artist"], ["TAG:album", "Album"]]) if (get(k)) out.push([n, get(k)]);
                const pages = rest.find(l => l.startsWith("Pages:")); if (pages) out.push(["Pages", pages.slice(6).trim()]);
                root.facts = [["Kind", mime], ...out];
            }
        }
    }
    Column {
        x: 16; y: 16
        width: 224
        spacing: 14
        Rectangle {
            width: parent.width
            height: Math.round(width * 0.78)
            radius: Theme.pic(18)
            color: "transparent"
            Image {
                id: shot
                anchors.fill: parent
                readonly property string end: root.f ? root.pane.folder.end(root.f) : ""
                source: root.f ? Files.direct.includes(end) && root.f.path.startsWith("/") && root.f.size < 4e7 ? Files.address(root.f.path) : (Files.thumbs, Files.thumb(root.f, end, true)) : ""
                sourceSize: Qt.size(560, 440)
                autoTransform: true
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                opacity: status === Image.Ready ? 1 : 0
                Fade on opacity { come: 220 }
                scale: status === Image.Ready ? 1 : 0.96
                Behavior on scale { NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutQuint } }
            }
            Picture { anchors.centerIn: parent; visible: shot.status !== Image.Ready; width: 130; height: 110; large: true; f: root.f ?? (root.many > 1 ? null : { path: root.pane?.folder.place ?? "", name: (root.pane?.folder.place ?? "").split("/").pop(), dir: true, size: root.pane?.folder.here.length ?? 0 }) }
            Icon { anchors.centerIn: parent; visible: root.many > 1; path: Icons.box; size: 64; line: 1; color: Theme.soft }
        }
        Label { width: parent.width; value: false; text: root.many > 1 ? root.many + " items" : root.f?.name ?? root.pane?.folder.title(root.pane.folder.place) ?? ""; size: 16; strong: true; wrapMode: Text.Wrap; maximumLineCount: 4 }
        Column {
            width: parent.width
            spacing: 8
            Repeater {
                model: {
                    const f = root.f, fold = root.pane?.folder;
                    if (!fold) return [];
                    if (root.many > 1) return [["Size", Files.size(root.pane.chosen.reduce((a, x) => a + (x.dir ? fold.sizes[x.path] ?? 0 : x.size), 0))]];
                    if (!f) return [["Items", String(fold.here.length)]];
                    return [["Size", root.pane.size(f)], ...(f.time ? [["Changed", Qt.formatDateTime(new Date(f.time), "d MMM yyyy, HH:mm")]] : []), ...(f.from ? [["Was in", f.from.replace(/\/[^\/]*$/, "").replace(Prefs.home, "~")]] : []), ...root.facts];
                }
                Column { id: fact; required property var modelData; width: parent.width; visible: modelData[1] !== ""; Label { text: fact.modelData[0]; size: 12; color: Theme.soft } Label { width: parent.width; text: fact.modelData[1]; size: 13; wrapMode: Text.Wrap; maximumLineCount: 3 } }
            }
        }
    }
}
