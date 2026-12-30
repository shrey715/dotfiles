pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// The window. Space or Escape closes it, the arrows go through the folder, and Return opens the file with its app.
PanelWindow {
    id: root
    readonly property var given: (Quickshell.env("PREVIEW") ?? "").split("\n").filter(Boolean)
    property var files: given                 // what the arrows go through: the files you picked, or the whole folder
    property int at: 0
    readonly property string path: files[at] ?? ""
    readonly property string name: path.split("/").pop()
    readonly property string url: "file://" + of.split("/").map(encodeURIComponent).join("/")
    readonly property string end: ending(of)
    function ending(path: string): string { return /\.[^\/]+$/.test(path) ? path.split(".").pop().toLowerCase() : ""; }

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "preview"

    // ---- which files

    Process {
        running: root.given.length === 1
        // In the order Thunar has them: folders first
        command: ["sh", "-c", 'cd -- "$(dirname -- "$1")" && find "$PWD" -mindepth 1 -maxdepth 1 ! -name ".*" -printf "%Y\\t%p\\n"', "beside", root.given[0] ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const first = root.given[0], all = text.split("\n").filter(Boolean).map(l => ({ dir: l[0] === "d", path: l.slice(2) })).sort((a, b) => b.dir - a.dir || a.path.localeCompare(b.path, undefined, { numeric: true, sensitivity: "base" })).map(f => f.path), here = all.findIndex(p => p.split("/").pop() === first.split("/").pop());
                if (here < 0) return;
                all[here] = first;
                root.files = all;
                root.at = here;
            }
        }
    }
    function go(by: int): void { const to = at + by; if (to >= 0 && to < files.length) at = to; }

    // ---- what it is

    property string kind: ""                  // image, moving, film, sound, pages, words, folder, box, letters or other
    property string mime
    property string detail                    // what `file` says about it, such as the size of a picture
    property real size: 0
    property real time: 0
    property string of: ""                    // the file this was found out for
    onPathChanged: { look.running = false; look.command = ["sh", "-c", 'stat -Lc "%s %Y" -- "$1"; file -Lb --mime-type -- "$1"; file -Lb -- "$1"', "look", path]; look.running = true; }
    Process {
        id: look
        stdout: StdioCollector {
            onStreamFinished: {
                const [numbers, mime, detail] = text.trim().split("\n"), [size, time] = (numbers ?? "0 0").split(" ").map(Number), path = look.command[4], e = root.ending(path);
                // Made anew for each file
                root.kind = "";
                root.of = path;
                root.size = size;
                root.time = time * 1000;
                root.mime = mime ?? "";
                root.detail = detail ?? "";
                root.kind = mime === "inode/directory" ? "folder" : mime === "image/gif" ? "moving" : /^image\//.test(mime) ? "image" : /^video\//.test(mime) ? "film" : /^audio\//.test(mime) ? "sound" : mime === "application/pdf" ? "pages"
                    : /^font\/|font-(sfnt|ttf|otf)|opentype/.test(mime) ? "letters" : /zip|tar|x-7z|rar|gzip|x-xz|zstd|bzip|debian|java-archive|iso9660/.test(mime) ? "box"
                    : /^text\/|json|xml|javascript|x-shellscript|x-empty|toml|yaml/.test(mime) || size < 2e5 && /^(md|txt|log|conf|ini|csv|qml|rs|lua|toml|ya?ml|desktop|svg)$/.test(e) ? "words" : "other";
            }
        }
    }
    readonly property var kinds: ({ image: "Picture.qml", moving: "Picture.qml", film: "Film.qml", sound: "Film.qml", pages: "Pages.qml", words: "Words.qml", folder: "Inside.qml", box: "Inside.qml", letters: "Letters.qml", other: "" })
    readonly property string about: {
        const said = item?.said ?? "", d = new Date(time), day = Qt.formatDate(d, d.getFullYear() === new Date().getFullYear() ? "d MMM" : "d MMM yyyy");
        return [said, kind === "folder" ? "" : size >= 1e6 ? Disks.words(size) : Math.ceil(size / 1000) + " KB", time ? day : ""].filter(Boolean).join("  ·  ");
    }

    // ---- how it looks

    // It grows out of the file, which is where the pointer is when you chose it, and goes back there.
    readonly property var from: { const p = (Quickshell.env("PREVIEW_AT") ?? "").split(",").map(Number), x = p[0] - (screen?.x ?? 0), y = p[1] - (screen?.y ?? 0); return p.length === 2 && x >= 0 && y >= 0 && x < width && y < height ? Qt.point(x, y) : Qt.point(width / 2, height / 2); }
    property real grown: shown ? 1 : 0
    Glide on grown { named: "look"; time: 0.3; shrink: 0.2; bounce: 0.06 }
    property bool shown: false
    Component.onCompleted: shown = true
    function leave(): void { if (!shown) return; shown = false; (item?.stop ?? (() => {}))(); gone.start(); }
    Timer { id: gone; interval: Theme.t(170); onTriggered: Qt.quit() }
    function start(): void { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/open-file", path]); leave(); }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.leave() }
    readonly property Item item: inside.item
    readonly property size most: Qt.size(Math.round(width * 0.78), Math.round(height * 0.82) - 58)
    // As large as the content asks for, within the screen. While the next one loads, it stays as it was.
    property size room: Qt.size(520, 300)
    readonly property size wanted: item?.wanted ?? Qt.size(0, 0)
    function fit(): void { if (kind === "other") room = Qt.size(420, 260); else if (wanted.width > 0) room = Qt.size(Math.max(360, Math.min(most.width, wanted.width)), Math.max(item?.low ?? 120, Math.min(most.height, wanted.height))); }
    onWantedChanged: fit()
    onKindChanged: fit()
    onMostChanged: fit()

    RectangularShadow { anchors.fill: sheet; radius: sheet.radius; blur: 50; spread: 2; color: "#90000000"; opacity: sheet.opacity; scale: sheet.scale }
    Rectangle {
        id: sheet
        x: Math.round((root.width - width) / 2) + (root.from.x - root.width / 2) * (1 - root.grown)
        y: Math.round((root.height - height) / 2) + (root.from.y - root.height / 2) * (1 - root.grown)
        width: root.room.width + 16
        height: root.room.height + 66
        radius: Theme.r(26)
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        opacity: root.shown ? 1 : 0
        scale: 0.1 + 0.9 * root.grown
        Fade on opacity { go: 170 }
        Glide on width {}
        Glide on height {}
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }

        Item {
            x: 20
            width: parent.width - 32
            height: 58
            Column {
                anchors { left: parent.left; right: tools.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: 1
                Label { width: parent.width; text: root.name; strong: true; elide: Text.ElideMiddle }
                Label { width: parent.width; text: root.about; size: 12; color: Theme.soft }
            }
            Row {
                id: tools
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Button { visible: root.files.length > 1; size: 34; icon: Icons.back; enabledHere: root.at > 0; onTapped: root.go(-1) }
                Button { visible: root.files.length > 1; size: 34; icon: Icons.more; enabledHere: root.at < root.files.length - 1; onTapped: root.go(1) }
                Button { size: 34; icon: Icons.window; onTapped: root.start() }
                Button { size: 34; icon: Icons.close; onTapped: root.leave() }
            }
        }
        Item {
            x: 8
            y: 58
            width: parent.width - 16
            height: parent.height - 66
            clip: true
            Loader {
                id: inside
                anchors.fill: parent
                source: root.kinds[root.kind] ?? ""
                onLoaded: item.sheet = root
            }
            Column {
                anchors.centerIn: parent
                visible: root.kind === "other"
                spacing: 14
                Image { anchors.horizontalCenter: parent.horizontalCenter; source: root.mime ? Quickshell.iconPath(root.mime.replace("/", "-"), "text-x-generic") : ""; sourceSize: Qt.size(112, 112) }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.mime; size: 12; color: Theme.soft }
            }
        }
    }

    Item {
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if ([Qt.Key_Space, Qt.Key_Escape, Qt.Key_Q].includes(event.key)) { if (!event.isAutoRepeat) root.leave(); }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.start();
            else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up && !root.item?.scrolls) root.go(-1);
            else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down && !root.item?.scrolls) root.go(1);
            else if (root.item?.key) root.item.key(event);
        }
    }
}
