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

    property var kept: ({ open: "", save: "", newest: true, hidden: false })
    function keep(what: var): void { kept = Object.assign({}, kept, what); file.setText(JSON.stringify(kept)); }
    FileView { id: file; path: Quickshell.statePath("files.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.kept = Object.assign({}, root.kept, JSON.parse(text())); } catch (e) {} } }

    // An app may ask for a kind of file, not for its ending: which endings are image/*, for example.
    function endings(kind: string): var {
        const out = [], like = new RegExp("^" + kind.replace(/[.+]/g, "\\$&").replace(/\*/g, ".*") + "$");
        for (const line of globs.text().split("\n")) { const [, mime, glob] = line.split(":"); if (glob && like.test(mime)) out.push(glob); }
        return out;
    }
    FileView { id: globs; path: "/usr/share/mime/globs2"; preload: false; blockLoading: true; printErrors: false }
}
