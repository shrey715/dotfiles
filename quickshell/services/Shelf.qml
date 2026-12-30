pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Files kept close: dropped on the notch in the middle, and dragged out again wherever they are needed. They stay where they
// are on the disk; this only remembers which. notches/ShelfPanel.qml shows them.
Singleton {
    id: root
    property var files: []           // paths, the newest first
    property bool coming: false      // files from elsewhere are held over the notch
    property bool leaving: false     // one from here is on its way out
    onComingChanged: { if (coming) Phones.refresh(); else gone.restart(); }
    // Pulled away without letting go
    Timer { id: gone; interval: 450; onTriggered: if (!root.coming && !shut.running && Ui.open === "shelf" && root.pulled) { root.pulled = false; Ui.close(); } }
    property bool pulled: false      // it was opened by files held over it, so it closes again by itself

    function address(path: string): string { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
    function paths(urls: var): var { return [...urls].map(String).filter(u => u.startsWith("file://")).map(u => decodeURIComponent(u.replace(/^file:\/\/[^\/]*/, ""))); }
    function keep(next: var): void { files = next; file.setText(JSON.stringify(next)); }
    function add(urls: var): void {
        const more = paths(urls);
        if (!more.length) return;
        keep([...more, ...files.filter(f => !more.includes(f))].slice(0, 40));
        shut.restart();
    }
    function give(urls: var, device: var): void { const all = paths(urls); if (all.length) Phones.hand(all.map(address), device); shut.restart(); }
    Timer { id: shut; interval: 1500; onTriggered: if (Ui.open === "shelf" && root.pulled) { root.pulled = false; Ui.close(); } }
    function drop(path: string): void { keep(files.filter(f => f !== path)); }
    function clear(): void { const was = files; keep([]); Undo.offer("Shelf cleared", () => root.keep(was), null); }
    function copy(): void { Quickshell.execDetached(["sh", "-c", 'printf "%s\\r\\n" "$@" | wl-copy -t text/uri-list', "copy", ...files.map(address)]); Ui.show({ kind: "words", icon: Icons.clip, text: files.length === 1 ? "File copied" : files.length + " files copied" }, 1600); }

    // What was deleted or moved in the meantime isn't shown any more.
    function look(): void { if (files.length) { there.command = ["sh", "-c", 'for f; do [ -e "$f" ] && printf "%s\\0" "$f"; done; true', "there", ...files]; there.running = true; } }
    Process { id: there; stdout: StdioCollector { onStreamFinished: { const all = text.split("\0").filter(Boolean); if (all.length < root.files.length) root.keep(root.files.filter(f => all.includes(f))); } } }
    FileView { id: file; path: Quickshell.statePath("shelf.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.files = JSON.parse(text()); } catch (e) {} } }

    // A picture of itself, or of its kind
    function photo(path: string): bool { return /\.(png|jpe?g|webp|gif|bmp|svg|avif)$/i.test(path); }
    function sign(path: string): string {
        const e = path.split("/").pop().match(/\.(\w+)$/)?.[1].toLowerCase() ?? "";
        const kind = !e ? "folder" : e === "pdf" ? "application-pdf" : /^(zip|gz|xz|7z|rar|tar|zst|deb|iso)$/.test(e) ? "package-x-generic" : /^(mp3|flac|ogg|wav|m4a|opus)$/.test(e) ? "audio-x-generic" : /^(mp4|mkv|webm|mov|avi)$/.test(e) ? "video-x-generic" : photo(path) ? "image-x-generic" : "text-x-generic";
        return Quickshell.iconPath(kind, "text-x-generic");
    }
}
