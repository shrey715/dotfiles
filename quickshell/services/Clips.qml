pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What was copied, kept by cliphist. clipboard@.service does the listening.
Singleton {
    id: root
    property var list: []     // { id, text, picture, note }
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") + "/clips"

    function refresh(): void { look.running = true; }
    function take(clip: var): void { Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "take", clip.id]); }
    function drop(clip: var): void {
        list = list.filter(c => c.id !== clip.id);
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\t" "$1" | cliphist delete; rm -f "$2/$1"', "drop", clip.id, folder]);
    }
    function wipe(): void {
        list = [];
        Quickshell.execDetached(["sh", "-c", 'cliphist wipe; rm -rf "$1"; wl-copy --clear', "wipe", folder]);
    }
    Process {
        id: look
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.list = text.split("\n").filter(Boolean).map(line => {
                const at = line.indexOf("\t"), words = line.slice(at + 1);
                const data = words.match(/^\[\[ binary data (.+?) (\w+) (\d+x\d+) \]\]$/);
                return { id: line.slice(0, at), text: data ? "Picture" : words.trim(), picture: !!data, note: data ? data[3].replace("x", " × ") + "  ·  " + data[1] : "" };
            }).filter(c => c.text)
        }
    }
}
