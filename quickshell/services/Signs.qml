pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Emoji, faces and signs, for notches/Symbols.qml. symbols/make writes the list. It is read when it is first needed.
Singleton {
    id: root
    property int watchers: 0
    property var emoji: []            // { c, n: name, w: more words, t: has skin tones }
    property var faces: []
    property var signs: []
    property var recent: []
    property int tone: 0              // 0 is none, then from light to dark
    readonly property var tones: ["", "🏻", "🏼", "🏽", "🏾", "🏿"]

    function toned(it: var): string {
        if (!it?.t || !tone) return it?.c ?? "";
        const all = Array.from(it.c);
        return all[0] + tones[tone] + all.slice(all[1] === "\ufe0f" ? 2 : 1).join("");
    }
    // Copied, and pasted where you were. Terminals have other keys for that.
    function put(what: string): void {
        recent = [what, ...recent.filter(r => r !== what)].slice(0, 33);
        save();
        Quickshell.execDetached(["sh", "-c", `
            printf %s "$1" | wl-copy; sleep 0.25
            case "$(hyprctl activewindow -j | jq -r .class)" in ""|null) exit ;; kitty|*erminal*|foot|Alacritty) mods="CTRL SHIFT" ;; *) mods=CTRL ;; esac
            hyprctl dispatch "hl.dsp.send_shortcut({ mods = \\"$mods\\", key = \\"V\\", window = \\"activewindow\\" })"
        `, "put", what]);
    }
    function pick(which: int): void { tone = which; save(); }
    function save(): void { memory.setText(JSON.stringify({ recent, tone })); }

    FileView {
        path: root.watchers > 0 ? Quickshell.shellPath("symbols/symbols.json") : ""
        onLoaded: { const all = JSON.parse(text()); root.emoji = all.emoji; root.faces = all.faces; root.signs = all.signs; }
    }
    FileView {
        id: memory
        path: Quickshell.statePath("symbols.json")
        printErrors: false
        blockLoading: true
        onLoaded: { try { const was = JSON.parse(text()); root.recent = was.recent ?? []; root.tone = was.tone ?? 0; } catch (e) {} }
    }
    onWatchersChanged: if (!watchers) { emoji = []; faces = []; signs = []; }
}
