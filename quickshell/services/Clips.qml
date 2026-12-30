pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// What was copied, kept by cliphist. clipboard@.service does the listening.
Singleton {
    id: root
    property var known: []    // { id, text, picture, note }
    property var hid: []      // the ids that were deleted, but not for good yet
    readonly property var list: known.filter(c => !hid.includes(c.id))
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
    // A copied color, in the ways it can be written: { color, forms: [{ name, text }] }
    function tint(text: string): var {
        const t = text.trim(), hex = t.match(/^#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i), call = t.match(/^(rgb|hsl)a?\(\s*([\d.]+)(?:deg)?[\s,]+([\d.]+)%?[\s,]+([\d.]+)%?(?:[\s,\/]+([\d.]+)(%?))?\s*\)$/i);
        if (!hex && !call) return null;
        let c;
        if (hex) { const h = hex[1].length === 3 ? [...hex[1]].map(x => x + x).join("") : hex[1], at = i => parseInt(h.slice(i, i + 2), 16) / 255; c = Qt.rgba(at(0), at(2), at(4), h.length === 8 ? at(6) : 1); }
        else { const [x, y, z] = [2, 3, 4].map(i => Number(call[i])), a = call[5] === undefined ? 1 : Number(call[5]) / (call[6] ? 100 : 1); c = call[1].toLowerCase() === "rgb" ? Qt.rgba(x / 255, y / 255, z / 255, a) : Qt.hsla(x % 360 / 360, y / 100, z / 100, a); }
        const n = v => Math.round(v * 255), two = v => n(v).toString(16).padStart(2, "0"), clear = c.a < 1, end = clear ? `, ${Math.round(c.a * 100) / 100})` : ")", hue = Math.round(Math.max(0, c.hslHue) * 360) % 360;
        return { color: c, forms: [{ name: "HEX", text: "#" + two(c.r) + two(c.g) + two(c.b) + (clear ? two(c.a) : "") }, { name: "RGB", text: `rgb${clear ? "a" : ""}(${n(c.r)}, ${n(c.g)}, ${n(c.b)}${end}` }, { name: "HSL", text: `hsl${clear ? "a" : ""}(${hue}, ${Math.round(c.hslSaturation * 100)}%, ${Math.round(c.hslLightness * 100)}%${end}` }] };
    }

    // What was copied stays when its app closes: the last of the history is offered again. Hyprland tells nobody when a copy is
    // gone, so this looks whenever a window has closed: soon, and once more for an app that takes its time to end. Nothing runs
    // in between. What offers it is in a group of its own, so it outlives this shell.
    function start(): void {}
    Connections { target: Hyprland; enabled: Prefs.now.keepClips === true; function onRawEvent(event: HyprlandEvent): void { if (event.name === "closewindow") { soon.restart(); late.restart(); } } }
    Timer { id: soon; interval: 400; onTriggered: root.rescue() }
    Timer { id: late; interval: 3000; onTriggered: root.rescue() }
    function rescue(): void { if (!there.running) there.running = true; }
    Process { id: there; command: ["sh", "-c", 'case $(wl-paste --list-types 2>&1) in "Nothing is copied") cliphist list | head -c 1 | grep -q . ;; *) exit 1 ;; esac']; onExited: code => { if (!code) Launch.app(["sh", "-c", 'cliphist list | head -n 1 | cliphist decode | wl-copy'], "clipboard", ""); } }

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
        hid = ids;
        Undo.offer(text, () => root.hid = [], () => {
            after?.();
            Quickshell.execDetached(["sh", "-c", 'dir=$1; shift; for id; do printf "%s\\t\\n" "$id"; done | cliphist delete; for id; do rm -f "$dir/$id"; done', "drop", folder, ...ids]);
            root.known = root.known.filter(c => !ids.includes(c.id));
            root.hid = [];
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
