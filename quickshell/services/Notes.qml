pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Notes on the desktop. They are in ~/.local/share/desktop/notes.json.
Singleton {
    id: root
    property var list: []            // { id, text, x, y, w, h, tint, screen }
    property string fresh: ""        // the one that was just made, which gets the keyboard
    function add(text: string, x: real, y: real, screen: string): void {
        const id = String(Date.now()), n = list.length % 6;
        fresh = text ? "" : id;   // first, because the note is made as soon as the list changes
        list = [...list, { id, text, x: x >= 0 ? x : 830 + n * 36, y: y >= 0 ? y : 120 + n * 36, w: 260, h: 180, tint: 0, screen }];
        save.restart();
    }
    // What is typed is kept where it is, so the note isn't drawn again at every letter.
    function change(id: string, what: var): void { const it = list.find(n => n.id === id); if (it) { Object.assign(it, what); save.restart(); } }
    function drop(id: string): void { gone = list.find(n => n.id === id) ?? null; list = list.filter(n => n.id !== id); save.restart(); undo.restart(); }
    property var gone: null          // the last one thrown away, for a while
    function back(): void { if (gone) { list = [...list, gone]; gone = null; save.restart(); } }
    Timer { id: undo; interval: 8000; onTriggered: root.gone = null }
    Timer { id: save; interval: 600; onTriggered: root.write() }
    function write(): void { save.stop(); file.setText(JSON.stringify(list, null, 1) + "\n"); }
    FileView {
        id: file
        path: (Quickshell.env("XDG_DATA_HOME") || Prefs.home + "/.local/share") + "/desktop/notes.json"
        printErrors: false
        blockLoading: true
        onLoaded: { try { const all = JSON.parse(text()); if (Array.isArray(all)) root.list = all.filter(n => n && n.id).map(n => Object.assign({ text: "", x: 480, y: 120, w: 260, h: 180, tint: 0, screen: "" }, n)); } catch (e) {} }
    }
}
