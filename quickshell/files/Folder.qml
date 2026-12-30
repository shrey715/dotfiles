import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs
import qs.services

// One folder as it is shown: where it is, what is in it, how that is sorted and narrowed down, and the way back. The file manager
// has one for each side of a tab, and the window to open and save files has one too.
// A place is a path, or "recent", "trash", or the inside of an archive: "arc:/home/you/a.zip|folder/in/it"
Item {
    id: root
    visible: false
    property string place: ""
    property var past: []
    property var future: []
    property bool live: true                    // it is seen, so it is kept up to date
    signal moved                                // to another place

    // ---- ways to get around

    readonly property var arc: { const m = /^arc:(.*)\|(.*)$/.exec(place); return m ? { file: m[1], inner: m[2] } : null; }
    readonly property bool real: place.startsWith("/")
    readonly property string home: Prefs.home
    property int way: 1                         // 1 when it goes further in, -1 on the way back: the list comes from that side
    function go(to: string): void {
        way = place.startsWith(to === "/" ? "/" : to + "/") ? -1 : 1;
        const next = to.length > 1 && to.startsWith("/") ? to.replace(/\/+$/, "") : to;
        if (!next || next === place) return;
        if (place) { past = [...past.slice(-60), place]; future = []; }
        jump(next);
    }
    function jump(to: string): void { typed = ""; place = to; moved(); }
    function back(): void { if (!past.length) return; way = -1; const to = past[past.length - 1]; future = [place, ...future]; past = past.slice(0, -1); jump(to); }
    function forward(): void { if (!future.length) return; way = 1; const to = future[0]; past = [...past, place]; future = future.slice(1); jump(to); }
    function above(of: string): string {
        const m = /^arc:(.*)\|(.*)$/.exec(of);
        if (m) return m[2] ? "arc:" + m[1] + "|" + m[2].split("/").slice(0, -1).join("/") : m[1].replace(/\/[^\/]*$/, "") || "/";
        return !of.startsWith("/") ? home : of.replace(/\/[^\/]*$/, "") || "/";
    }
    // The folder it came from is chosen there.
    function up(): void { if (place === "/") return; const from = place; want = arc && !arc.inner ? arc.file : from; go(above(from)); }
    property string want: ""                    // to choose once it is listed
    function title(of: string): string { const m = /^arc:(.*)\|(.*)$/.exec(of), p = m ? m[2] || m[1] : of; return of === "recent" ? "Recent" : of === "trash" ? "Trash" : of === home ? "Home" : of === "/" ? "System" : p.split("/").pop(); }

    // ---- what is typed into the box: words narrow this down and then search below, and a path is a place

    property string typed: ""
    readonly property bool isPath: /^(\/|~|\.\.?\/)/.test(typed)
    // While a path is typed, its folder is shown.
    readonly property string shown: {
        if (!isPath) return place;
        const base = real ? place : home, full = typed.replace(/^~(?=\/|$)/, home).replace(/^\.\//, base + "/").replace(/^\.\.\//, above(base) + "/");
        return full.replace(/\/[^\/]*$/, "") || "/";
    }
    onShownChanged: look()

    // ---- what is there: { path, name, dir, size, time, mode, link, broken }

    property var here: []
    property var found: []                      // in the folders below
    property var places: []                     // where "recent" looks
    // The folder you come from stays until the next one is read. Only one that takes its time makes it pale.
    property string listed: ""                  // the folder `here` is of
    property bool late: false
    property string problem: ""
    Timer { id: slow; interval: 150; onTriggered: root.late = true }
    // Rows glide when the same folder changes, or while you type. A new folder is there at once.
    property bool glides: false
    Timer { id: still; interval: 260; onTriggered: root.glides = true }
    readonly property string tool: Prefs.home + "/.local/bin/desk-fm"
    function read(text: string, base: string): var {
        const out = [];
        for (const l of text.split("\0")) {
            if (!l) continue;
            const [kind, size, time, mode, ...rest] = l.split("\t"), name = rest.join("\t");
            out.push({ path: base + name, name, dir: kind[1] === "d", link: kind[0] === "l", broken: kind[1] === "l", size: Number(size), time: /^[\d.]+$/.test(time) ? Number(time) * 1000 : Date.parse(time.replace(" ", "T")) || 0, mode });
        }
        return out;
    }
    // What names are sorted by: 2 comes before 10, and é beside e. Made once, because comparing is done very often.
    function key(name: string): string { return name.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/\d+/g, n => n.padStart(10, "0")); }
    function keyed(f: var): var { if (!f.key) f.key = key(f.name); return f; }
    // From `find` and the archives: a whole path
    readonly property string shape: "%y%Y\\t%s\\t%T@\\t%m\\t%p\\0"
    function readWhole(text: string): var { return read(text, "").map(f => Object.assign(f, { name: f.path.split("/").pop() })); }
    function look(): void {
        if (!shown) return;
        const m = /^arc:(.*)\|(.*)$/.exec(shown);
        if (m && inside.file === m[1]) return take(shown, peel(m[2]));
        list.command = shown === "recent" ? ["sh", "-c", 'shape=$1; shift; fdfind -0 -t f --max-depth 4 --changed-within 3weeks -E node_modules . "$@" 2>/dev/null | xargs -0 -r sh -c \'shape=$1; shift; find "$@" -maxdepth 0 -printf "$shape"\' _ "$shape"', "recent", shape, ...places]
            : shown === "trash" ? [tool, "trashed"] : m ? [Prefs.home + "/.local/bin/desk-archive", "list", m[1]] : [tool, "list", shown];
        list.of = shown;
        if (shown !== listed) { glides = false; slow.restart(); }
        list.running = false;
        list.running = true;
    }
    Process {
        id: list
        property string of
        stderr: StdioCollector { id: wrong }
        stdout: StdioCollector { id: said }
        onExited: code => {
            if (of !== root.shown) return;
            const m = /^arc:(.*)\|(.*)$/.exec(of), text = said.text;
            root.problem = code && !text ? wrong.text.trim() || "Can't be opened" : "";
            if (m) { inside.file = m[1]; inside.all = root.readWhole(text); return root.take(of, root.peel(m[2])); }
            if (of === "trash") {
                const out = [], parts = text.split("\0");
                for (let i = 0; i + 1 < parts.length; i += 2) { const [kind, size, at, ...rest] = parts[i].split("\t"), from = rest.join("\t"), path = parts[i + 1]; out.push({ path, name: (from || path).split("/").pop(), from, dir: kind[1] === "d", size: Number(size), time: Date.parse(at) || 0, mode: "", link: false, broken: false }); }
                return root.take(of, out);
            }
            root.take(of, of === "recent" ? root.readWhole(text) : root.read(text, of === "/" ? "/" : of + "/"));
        }
    }
    function take(of: string, all: var): void {
        slow.stop();
        late = false;
        still.restart();
        const same = listed === of;
        all.forEach(keyed);
        if (!same) { open = {}; sizes = {}; }
        listed = of;
        here = all;
        found = [];
        if (Files.kept.sizes && of.startsWith("/")) weigh.look(of);
        for (const p of Object.keys(open)) unfold(p, true);
        hunt();
        read_(same);
    }
    signal read_(same: bool)                    // the list is new, of the same folder or another one

    // An archive is read once, and each folder in it is a part of that.
    QtObject { id: inside; property string file: ""; property var all: [] }
    function forget(): void { inside.file = ""; }
    function peel(inner: string): var {
        const start = inner ? inner + "/" : "", out = {};
        for (const f of inside.all) {
            if (!f.path.startsWith(start) || f.path === inner) continue;
            const rest = f.path.slice(start.length), name = rest.split("/")[0];
            if (rest === name) out[name] = Object.assign({}, f, { name, path: "arc:" + inside.file + "|" + f.path, inner: f.path, size: f.dir ? out[name]?.size ?? 0 : f.size });
            else { const d = out[name] ?? (out[name] = { path: "arc:" + inside.file + "|" + start + name, inner: start + name, name, dir: true, size: 0, time: f.time, mode: "", link: false, broken: false }); if (!rest.slice(name.length + 1).includes("/")) d.size++; }
        }
        return Object.values(out);
    }

    // Files that come and go
    FolderListModel { id: watch; folder: root.live && root.shown.startsWith("/") ? "file://" + encodeURI(root.shown).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""; showDotAndDotDot: false; showHidden: true; onCountChanged: if (root.listed === root.shown && !list.running) again.restart() }
    Timer { id: again; interval: 200; onTriggered: root.look() }
    onLiveChanged: if (live && listed) again.restart()
    Connections { target: Jobs; enabled: root.live; function onChanged(): void { again.restart(); } }

    // ---- searching below

    onTypedChanged: { found = []; if (!isPath && typed.trim().length > 1 && real) later.restart(); else later.stop(); }
    Timer { id: later; interval: 130; onTriggered: root.hunt() }
    property bool onlyFolders: false
    function hunt(): void {
        if (isPath || typed.trim().length < 2 || !real) return;
        const pattern = typed.trim().split(/\s+/).map(w => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*");
        search.of = typed;
        search.command = ["sh", "-c", 'timeout 4 fdfind -0 -i -I --min-depth 2 --max-results 150 $1 $2 -E node_modules -E __pycache__ -E .git -- "$3" "$4" | xargs -0 -r sh -c \'shape=$1; shift; find "$@" -maxdepth 0 -printf "$shape"\' _ "$5"', "search", hidden ? "-H" : "--no-hidden", onlyFolders ? "-td" : "--follow", pattern, place, shape];
        search.running = false;
        search.running = true;
    }
    readonly property bool hunting: search.running
    Process { id: search; property string of; stdout: StdioCollector { onStreamFinished: if (search.of === root.typed) root.found = root.readWhole(text).map(root.keyed) } }

    // ---- how much is in each folder, if you want to know

    property var sizes: ({})                    // path -> bytes
    Process {
        id: weigh
        property string of
        property var news: ({})
        function look(at: string): void { if (running && of === at) return; running = false; of = at; news = {}; command = ["nice", root.tool, "sizes", at]; running = true; }
        stdout: SplitParser { splitMarker: "\0"; onRead: line => { const i = line.indexOf("\t"); weigh.news[(weigh.of === "/" ? "/" : weigh.of + "/") + line.slice(i + 1)] = Number(line.slice(0, i)); if (!sum.running) sum.start(); } }
    }
    Timer { id: sum; interval: 250; onTriggered: if (weigh.of === root.listed) root.sizes = Object.assign({}, root.sizes, weigh.news) }
    readonly property bool weighs: Files.kept.sizes === true
    onWeighsChanged: if (weighs && listed.startsWith("/")) weigh.look(listed)

    // ---- folders that fold out in the list

    property var open: ({})                     // path -> what is in it
    function toggle(row: var): void { if (row.path in open) { const next = Object.assign({}, open); for (const p of Object.keys(next)) if (p === row.path || p.startsWith(row.path + "/")) delete next[p]; open = next; } else unfold(row.path, false); }
    function unfold(path: string, again: bool): void { if (!path.startsWith("/")) return; peek.createObject(root, { path, base: listed }); }
    Component {
        id: peek
        Process {
            id: one
            property string path
            property string base
            running: true
            command: [root.tool, "list", path]
            stdout: StdioCollector { onStreamFinished: if (root.listed === one.base) root.open = Object.assign({}, root.open, { [one.path]: root.read(text, one.path + "/").map(root.keyed) }) }
            onExited: destroy()
        }
    }

    // ---- as it is shown

    property bool hidden: false
    property string by: "name"                  // name, time, size, kind
    property bool down: false                   // the other way round
    readonly property string sorts: place === "recent" || place === "trash" ? "time" : by
    property bool grouped: false
    property var wants: null                    // which files the app wants, by their name
    function end(f: var): string { return Files.end(f); }
    function weight(f: var): real { return f.dir ? sizes[f.path] ?? (weighs ? -1 : f.size) : f.size; }
    function compare(a: var, b: var): real {
        const name = a.key < b.key ? -1 : a.key > b.key ? 1 : 0;
        return sorts === "time" ? b.time - a.time || name : sorts === "size" ? weight(b) - weight(a) || name : sorts === "kind" ? end(a).localeCompare(end(b)) || name : name;
    }
    readonly property date today: new Date(new Date().setHours(0, 0, 0, 0))
    function group(f: var): string {
        if (sorts === "time") { const days = Math.ceil((today - f.time) / 864e5), d = new Date(f.time); return days <= 0 ? "Today" : days === 1 ? "Yesterday" : days < 7 ? "Last seven days" : days < 31 ? "Last month" : Qt.formatDate(d, d.getFullYear() === today.getFullYear() ? "MMMM" : "yyyy"); }
        if (f.dir) return "Folders";
        if (sorts === "size") return f.size >= 1e9 ? "Over 1 GB" : f.size >= 1e8 ? "Over 100 MB" : f.size >= 1e6 ? "Over 1 MB" : "Small";
        if (sorts === "kind") return end(f) ? end(f).toUpperCase() : "Without an ending";
        const l = f.name.replace(/^\.+/, "").charAt(0).toUpperCase(); return /[A-Z]/.test(l) ? l : /\d/.test(l) ? "0 to 9" : "Other";
    }
    // { path, …, deep: how far in, group: its heading }
    readonly property var rows: {
        const words = isPath ? [] : typed.trim().toLowerCase().split(/\s+/).filter(Boolean), start = isPath ? typed.split("/").pop().toLowerCase() : "";
        const ok = f => (hidden || start.startsWith(".") || !f.name.startsWith(".")) && (f.dir || !onlyFolders && (!wants || wants.test(f.name)));
        const first = f => words.length && f.name.toLowerCase().startsWith(words[0]) ? 0 : 1, sign = down ? -1 : 1;
        const order = (a, b) => first(a) - first(b) || (sorts === "time" && grouped ? 0 : b.dir - a.dir) || sign * compare(a, b);
        const near = here.filter(f => ok(f) && (isPath ? f.name.toLowerCase().startsWith(start) : words.every(w => f.name.toLowerCase().includes(w)))).sort(order);
        const all = [], add = (list, deep) => { for (const f of list) { f.deep = deep; all.push(f); if (f.dir && f.path in open) add(open[f.path].filter(ok).sort(order), deep + 1); } };
        add(near, 0);
        for (const f of found.filter(f => ok(f) && !f.path.slice(0, f.path.length - f.name.length - 1).split("/").some(p => !hidden && p.startsWith("."))).sort(order)) { f.deep = 0; all.push(f); }
        return all.length > 20000 ? all.slice(0, 20000) : all;
    }
    // Of the words in the box that are a path: the rest of the name, as far as there is only one
    function finish(): string {
        const all = isPath ? rows : [];
        if (!all.length) return typed;
        let same = all[0].name;
        for (const f of all) while (!f.name.toLowerCase().startsWith(same.toLowerCase())) same = same.slice(0, -1);
        return typed.replace(/[^\/]*$/, "") + same + (all.length === 1 && all[0].dir ? "/" : "");
    }
}
