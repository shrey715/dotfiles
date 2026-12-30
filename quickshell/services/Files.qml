pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The windows to open and save files that are asked for right now, each by the socket of who asks (bin/desk-files), and what
// they remember.
Singleton {
    id: root
    property var lines: []
    function open(line: string): void { lines = [...lines, line]; }
    function done(line: string): void { lines = lines.filter(l => l !== line); }

    property var kept: ({ open: "", save: "", pickBy: "time", pickDown: false, pickIcons: false, hidden: false, by: "name", down: false, grouped: false, icons: false, zoom: 1, sizes: false, info: true, tabs: [] })

    // ---- the windows of the file manager: { id, folder, reveal: files to choose there }

    property var windows: []
    property int count: 0
    property var front: null                    // the last one that was used
    // Folders of other programs come into the window that is there already, as a tab.
    function show(folder: string, reveal: var): void {
        const at = folder || "";
        if (front && at) return front.come(at, reveal ?? []);
        windows = [...windows, { id: ++count, folder: at, reveal: reveal ?? [] }];
    }
    // Another program wants to show something (bin/desk-jobs.rs).
    function asked(what: string, uris: var): void {
        const paths = uris.map(plain).map(p => p.replace(/(.)\/+$/, "$1")).filter(p => p.startsWith("/"));
        if (what === "ShowFolders") for (const p of paths.slice(0, 10)) show(p, []); else reveal(paths);
        if (what === "ShowItemProperties") facts = Date.now();
    }
    property real facts: 0                      // since when the details of what is shown next are wanted
    function another(folder: string): void { windows = [...windows, { id: ++count, folder, reveal: [] }]; }
    function gone(id: int): void { windows = windows.filter(w => w.id !== id); }
    function plain(uri: string): string { return uri.startsWith("file://") ? decodeURIComponent(uri.slice(7)) : uri; }
    function address(path: string): string { return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F"); }
    // Each file in its folder, chosen
    function reveal(paths: var): void {
        const by = {};
        for (const p of paths) { const f = p.replace(/\/[^\/]*$/, "") || "/"; by[f] = [...(by[f] ?? []), p]; }
        for (const f of Object.keys(by)) show(f, by[f]);
    }
    function keep(what: var): void { kept = Object.assign({}, kept, what); file.setText(JSON.stringify(kept)); }
    FileView { id: file; path: Quickshell.statePath("files.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.kept = Object.assign({}, root.kept, JSON.parse(text())); } catch (e) {} } }

    // An app may ask for a kind of file, not for its ending: which endings are image/*, for example.
    function endings(kind: string): var {
        const out = [], like = new RegExp("^" + kind.replace(/[.+]/g, "\\$&").replace(/\*/g, ".*") + "$");
        for (const line of globs.text().split("\n")) { const [, mime, glob] = line.split(":"); if (glob && like.test(mime)) out.push(glob); }
        return out;
    }
    // ---- what a file looks like

    // The small pictures that are there, made by the thumbnailer all desktops share. It makes the missing ones when it is asked.
    property var thumbs: new Set()
    readonly property string small: Prefs.home + "/.cache/thumbnails/"
    function lookThumbs(): void { thumbList.running = true; }
    Process { id: thumbList; command: ["sh", "-c", 'cd "$1" && ls large normal 2> /dev/null', "thumbs", root.small]; stdout: StdioCollector { onStreamFinished: { const out = new Set(); let at = ""; for (const l of text.split("\n")) if (l.endsWith(":")) at = l.slice(0, -1); else if (l) out.add(at + "/" + l); root.thumbs = out; } } }
    readonly property var pictures: ["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp", "avif", "ico"]
    readonly property var direct: ["png", "jpg", "jpeg", "gif", "svg", "bmp", "ico"]      // what can be shown without the thumbnailer
    readonly property var others: ["webp", "avif", "mp4", "mkv", "webm", "mov", "avi", "m4v", "pdf", "epub", "odt", "docx", "ttf", "otf", "raw", "heic", "tif", "tiff", "psd"]
    // What to show for a file, or nothing. `large` is for icons.
    function thumb(f: var, end: string, large: bool): string {
        const image = direct.includes(end);
        if (f.dir || !f.path.startsWith("/") || !image && !others.includes(end)) return "";
        const whole = address(f.path), name = Qt.md5(whole) + ".png", size = large && thumbs.has("large/" + name) ? "large/" : thumbs.has("normal/" + name) ? "normal/" : thumbs.has("large/" + name) ? "large/" : "";
        if (size) return "file://" + small + size + name;
        if (image && f.size < 3e7) return whole;
        wish(whole, end);
        return "";
    }
    // Up to three pictures of a folder, for its icon. Each folder is looked into once.
    property var peeks: ({})                    // path -> what to show
    property var peeked: ({})
    property var waiting: []
    function peek(path: string): void { if (path in peeked || !path.startsWith("/")) return; peeked[path] = true; waiting.push(path); Qt.callLater(peekNext); }
    function peekNext(): void { if (peeker.running || !waiting.length) return; peeker.of = waiting.splice(0, 40); peeker.running = true; }
    Process {
        id: peeker
        property var of: []
        command: ["sh", "-c", 'for d; do echo "/$d"; timeout 1 find "$d" -mindepth 1 -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \\) ! -name ".*" -size -12M 2> /dev/null | head -3; done', "peek", ...of]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = Object.assign({}, root.peeks);
                let at = "";
                for (const l of text.split("\n").filter(Boolean)) if (l.startsWith("//")) next[at = l.slice(1)] = []; else next[at].push(root.thumb({ path: l, dir: false, size: 1 }, l.split(".").pop().toLowerCase(), false));
                root.peeks = next;
                Qt.callLater(root.peekNext);
            }
        }
    }
    property var wished: ({})
    property var wishes: []
    function wish(uri: string, end: string): void { if (uri in wished) return; wished[uri] = true; wishes.push([uri, end]); soon.restart(); }
    readonly property var mimes: ({ mp4: "video/mp4", mkv: "video/x-matroska", webm: "video/webm", mov: "video/quicktime", avi: "video/x-msvideo", m4v: "video/mp4", webp: "image/webp", avif: "image/avif", pdf: "application/pdf", epub: "application/epub+zip", odt: "application/vnd.oasis.opendocument.text", docx: "application/vnd.openxmlformats-officedocument.wordprocessingml.document", ttf: "font/ttf", otf: "font/otf", tif: "image/tiff", tiff: "image/tiff", heic: "image/heif", psd: "image/vnd.adobe.photoshop", raw: "image/x-dcraw" })
    Timer {
        id: soon
        interval: 300
        onTriggered: {
            const some = root.wishes.splice(0, 60);
            if (!some.length) return;
            Quickshell.execDetached(["busctl", "--user", "--quiet", "call", "org.freedesktop.thumbnails.Thumbnailer1", "/org/freedesktop/thumbnails/Thumbnailer1", "org.freedesktop.thumbnails.Thumbnailer1", "Queue", "asasssu", String(some.length), ...some.map(s => s[0]), String(some.length), ...some.map(s => root.mimes[s[1]] ?? "application/octet-stream"), "normal", "default", "0"]);
            fresh.tries = 0;
            fresh.restart();
        }
    }
    Timer { id: fresh; property int tries: 0; interval: 1500; repeat: true; onTriggered: { root.lookThumbs(); if (++tries >= 4) stop(); } }
    function end(f: var): string { return f.dir || !/\.[^.]+$/.test(f.name) ? "" : f.name.split(".").pop().toLowerCase(); }
    // Its icon in the Dots theme (icons/make.py). Folders have marks by what they are for, and files by their kind.
    readonly property var special: ({ Downloads: "folder-download", Documents: "folder-documents", Pictures: "folder-pictures", Music: "folder-music", Videos: "folder-videos", Desktop: "user-desktop", Public: "folder-publicshare", Templates: "folder-templates", ".git": "folder-git", src: "folder-code" })
    function dotted(f: var, end: string): string {
        if (f.dir) return f.path === Prefs.home ? "user-home" : special[f.name] ?? "folder";
        return pictures.includes(end) || /^(tiff?|heic|psd|raw|xcf|kra)$/.test(end) ? "image-x-generic" : /^(mp3|flac|ogg|wav|m4a|opus|aac)$/.test(end) ? "audio-x-generic" : /^(mp4|mkv|webm|mov|avi|m4v)$/.test(end) ? "video-x-generic" : end === "pdf" ? "application-pdf" : end === "iso" ? "application-x-cd-image" : packed(end) || /^(deb|rpm|flatpak)$/.test(end) ? "package-x-generic"
            : /^(xlsx?|ods|csv|tsv)$/.test(end) ? "x-office-spreadsheet" : /^(pptx?|odp)$/.test(end) ? "x-office-presentation" : /^(ttf|otf|woff2?)$/.test(end) ? "font-x-generic" : /^(sh|appimage|exe|run|bin|desktop|so)$/.test(end) ? "application-x-executable" : /^(gpg|asc|pem|key|crt|kdbx)$/.test(end) ? "application-pgp-keys"
            : /^(js|ts|tsx|jsx|py|rs|c|h|cpp|hpp|go|java|kt|lua|qml|html|css|scss|json|xml|ya?ml|toml|sql|rb|php|swift)$/.test(end) ? "text-x-script" : "text-x-generic";
    }
    function icon(f: var, end: string): string { return f.dir ? Icons.folder : pictures.includes(end) ? Icons.picture : /^(mp3|flac|ogg|wav|m4a|opus)$/.test(end) ? Icons.note : /^(mp4|mkv|webm|mov|avi|m4v)$/.test(end) ? Icons.film : packed(end) ? Icons.box : Icons.page; }
    function packed(end: string): bool { return /^(zip|gz|tgz|xz|txz|zst|tzst|bz2|tbz2|7z|rar|tar|jar|cab|iso)$/.test(end); }
    function size(bytes: real): string { return bytes >= 1e6 && bytes < 9.95e6 ? (bytes / 1e6).toFixed(1).replace(".0", "") + " MB" : bytes >= 1e6 ? Disks.words(bytes) : bytes < 1000 ? bytes + " B" : Math.round(bytes / 1000) + " KB"; }
    function when(time: real): string { const d = new Date(time), now = new Date(); return d.toDateString() === now.toDateString() ? Prefs.clock(d) : Qt.formatDate(d, d.getFullYear() === now.getFullYear() ? "d MMM" : "d MMM yyyy"); }

    FileView { id: globs; path: "/usr/share/mime/globs2"; preload: false; blockLoading: true; printErrors: false }
}
