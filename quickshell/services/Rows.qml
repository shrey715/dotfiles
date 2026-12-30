pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Every single setting by its name, for the launcher and the search in Settings. It reads the names from the pages
// themselves (settings/*.qml), so a new one is found without being added anywhere.
Singleton {
    id: root
    property var list: []            // [{ name, group, part }]
    function load(): void { if (!list.length) read.running = true; }
    // The setting of a page that these words mean
    function first(part: string, words: string): var {
        const w = words.trim().toLowerCase(), mine = w ? list.filter(r => r.part === part) : [];
        return mine.find(r => r.name.toLowerCase().startsWith(w)) ?? mine.find(r => (" " + r.name.toLowerCase()).includes(" " + w)) ?? null;
    }
    function words(part: string): string { return list.filter(r => r.part === part).map(r => r.name).join(" "); }
    Process {
        id: read
        workingDirectory: Quickshell.shellPath("settings")
        command: ["sh", "-c", `grep -HoE '\\b(name|title): "[^"]+"|Component \\{ id: \\w+; \\w+|"[^"]+": \\[Icons\\.\\w+, \\w+\\]' *.qml`]
        stdout: StdioCollector {
            onStreamFinished: {
                const pages = {}, ids = {}, found = [];
                let file = "", group = "";
                for (const line of text.split("\n")) {
                    const at = line.indexOf(":"), from = line.slice(0, at), what = line.slice(at + 1);
                    if (from !== file) { file = from; group = ""; }
                    const page = /^Component \{ id: (\w+); (\w+)/.exec(what), look = /^"([^"]+)": \[Icons\.\w+, (\w+)\]/.exec(what), row = /^(name|title): "(.+)"$/.exec(what);
                    if (page) ids[page[1]] = page[2] + ".qml";
                    else if (look) pages[look[2]] = look[1];
                    else if (row && row[1] === "title") { group = row[2]; found.push({ file, name: group, group: "" }); }
                    // A name that goes on in code isn't one you would look for.
                    else if (row && !/[ ,]$/.test(row[2]) && !["Custom", "Location not set"].includes(row[2])) found.push({ file, name: row[2], group });
                }
                const part = {};
                for (const id of Object.keys(ids)) part[ids[id]] = pages[id];
                root.list = found.filter(f => part[f.file] && f.name !== part[f.file]).map(f => ({ name: f.name, group: f.group, part: part[f.file] }));
            }
        }
    }
}
