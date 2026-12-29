pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What was copied, kept by cliphist. clipboard@.service does the listening.
Singleton {
    id: root
    property var known: []    // { id, text, picture, note }
    property var gone: []     // the ids that were deleted, but not for good yet
    readonly property var list: known.filter(c => !gone.includes(c.id))
    // Those you pinned have a copy of their own, because cliphist forgets the oldest and everything when you clear it.
    property var pins: []
    readonly property var all: [...pins, ...list.filter(c => c.picture || !pins.some(p => p.text === c.text))]
    readonly property string pinned: Quickshell.statePath("pins")
    FileView { id: index; path: Quickshell.statePath("pins.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.pins = JSON.parse(text()); } catch (e) {} } }
    function keep(all: var): void { pins = all; index.setText(JSON.stringify(all)); }
    function pin(clip: var): void {
        if (clip.pin) { keep(pins.filter(p => p.id !== clip.id)); Quickshell.execDetached(["rm", "-f", "--", pinned + "/" + clip.id]); return; }
        const id = "pin" + Date.now();
        Quickshell.execDetached(["sh", "-c", 'umask 077; mkdir -p "$2"; cliphist decode "$1" > "$2/$3"', "pin", clip.id, pinned, id]);
        keep([Object.assign({}, clip, { id, pin: true }), ...pins]);
    }
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") + "/clips"

    function refresh(): void { look.running = true; }
    function take(clip: var): void {
        if (clip.pin) return Quickshell.execDetached(["sh", "-c", 'wl-copy < "$1"', "take", pinned + "/" + clip.id]);
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "take", clip.id]);
    }
    function drop(clip: var): void {
        if (clip.pin) return pin(clip);
        remove([clip.id], "Deleted", null);
    }
    // Only what was there: something you copy in the meantime stays.
    // `also` is run when it is final.
    function wipe(also: var): void {
        const newest = known[0]?.id;
        remove(list.map(c => c.id), "Clipboard cleared", () => { also?.(); if (root.known[0]?.id === newest) Quickshell.execDetached(["wl-copy", "--clear"]); });
    }
    function remove(ids: var, text: string, after: var): void {
        if (!ids.length) return after?.();
        Undo.finish();
        gone = ids;
        Undo.offer(text, () => root.gone = [], () => {
            after?.();
            Quickshell.execDetached(["sh", "-c", 'dir=$1; shift; for id; do printf "%s\\t\\n" "$id"; done | cliphist delete; for id; do rm -f "$dir/$id"; done', "drop", folder, ...ids]);
            root.known = root.known.filter(c => !ids.includes(c.id));
            root.gone = [];
        });
    }
    Process {
        id: look
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.known = text.split("\n").filter(Boolean).map(line => {
                const at = line.indexOf("\t"), words = line.slice(at + 1);
                const data = words.match(/^\[\[ binary data (.+?) (\w+) (\d+x\d+) \]\]$/);
                return { id: line.slice(0, at), text: data ? "Picture" : words.trim(), picture: !!data, note: data ? data[3].replace("x", " × ") + "  ·  " + data[1] : "" };
            }).filter(c => c.text)
        }
    }
    // The clipboard services look for this file before they start (systemd/clipboard@.service).
    function listen(): void { Quickshell.execDetached(["sh", "-c", 'if [ "$1" = no ]; then touch "$2"; else rm -f "$2"; fi; systemctl --user "$3" clipboard@text.service clipboard@image.service', "clips", Prefs.now.keepClips === true ? "yes" : "no", Prefs.home + "/.config/desktop/no-clipboard", Prefs.now.keepClips === true ? "start" : "stop"]); }
}
