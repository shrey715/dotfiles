pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What the launcher finds besides apps: sums, files, and which words are programs.
Singleton {
    id: root

    // ---- sums, units and money, worked out by qalc

    property string sum: ""         // what is being worked out
    property string result: ""      // empty until it is known

    // The same in qalc's words, or nothing when it isn't a sum.
    function asSum(typed: string): string {
        let text = typed.trim().replace(/×/g, "*").replace(/÷/g, "/");
        const forced = text.startsWith("=");
        text = text.replace(/^=\s*/, "").replace(/\s*=$/, "");
        text = text.replace(/([\d.]+)\s*%\s*of\s+(.+)$/i, "($1/100)*($2)").replace(/^(.+?)\s*([+-])\s*([\d.]+)\s*%$/, (all, base, sign, part) => `(${base})*(1${sign}${part}/100)`);
        const turn = text.match(/^(.*\d.*?)\s+(?:to|in|as|->)\s+([a-z\u00b5\u03bc°€$£₹¥\/^\d²³ ]+)$/i);
        if (turn) {
            const heat = { c: "celsius", "°c": "celsius", f: "fahrenheit", "°f": "fahrenheit", k: "kelvin" };
            const to = turn[2].trim(), from = turn[1].replace(/(\d)\s*(°?[cf])$/i, (all, n, unit) => n + " " + heat[unit.toLowerCase()]);
            return `${from} to -${heat[to.toLowerCase()] ?? to}`;
        }
        if (forced) return text;
        const plain = text.replace(/\b(sqrt|cbrt|sin|cos|tan|ln|log|abs|round|pi|e)\b/gi, "");
        return /^[\d\s+\-*\/^().,!%π]*$/.test(plain) && /\d/.test(text) && (/[+*\/^!%]|\d\s*-\s*[\d(]/.test(plain) || plain !== text) ? text : "";
    }
    function reckon(typed: string): void {
        const next = asSum(typed);
        if (next === sum) return;
        sum = next;
        if (!sum) result = "";
        else if (!work.running) work.go();
    }
    Process {
        id: work
        property string asked
        function go(): void { asked = root.sum; command = ["qalc", "-t", "-m", "800", "--", asked]; running = true; }
        stdout: StdioCollector { id: said }
        onExited: {
            if (asked !== root.sum) { if (root.sum) go(); return; }
            const text = said.text.trim().split("\n").pop();
            root.result = /error|undefined/i.test(text) ? "" : text.replace(/−/g, "-").replace(/^(-?[₹$€£¥])\s*(\d+\.\d+)$/, (all, sign, n) => sign + Number(n).toFixed(2));
            if (/^-?[₹$€£¥]|^[A-Z]{3} /.test(root.result)) rates.running = true;
        }
    }
    // Money needs today's rates. They come from the European Central Bank, at most once a day.
    Process {
        id: rates
        command: ["sh", "-c", 'mark="${XDG_CACHE_HOME:-$HOME/.cache}/desktop-settings/rates"; mkdir -p "${mark%/*}"; [ -n "$(find "$mark" -mmin -1440 2>/dev/null)" ] && exit 1; timeout 15 qalc -t -e 1 > /dev/null 2>&1 && touch "$mark"']
        onExited: code => { if (code === 0 && root.sum && !work.running) work.go(); }
    }

    // ---- files in your home folder

    property string words: ""
    property var files: []          // paths
    readonly property string home: Quickshell.env("HOME")
    function seek(typed: string): void {
        const next = typed.trim().length > 2 && !asSum(typed) && !/^[>=]/.test(typed) ? typed.trim() : "";
        if (next === words) return;
        words = next;
        if (words) wait.restart(); else files = [];
    }
    Timer { id: wait; interval: 140; onTriggered: if (!hunt.running) hunt.go() }
    Process {
        id: hunt
        property string asked
        function go(): void {
            asked = root.words;
            const pattern = asked.split(/\s+/).map(w => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*");
            command = ["timeout", "3", "fdfind", "--ignore-case", "--max-results", "200", "--color", "never", ...["node_modules", "__pycache__", "site-packages", "*.pyc", "*.class", "*.jar", "*.o", "*.so", "*.map"].map(x => "--exclude=" + x), "--", pattern, root.home];
            running = true;
        }
        stdout: StdioCollector { id: hits }
        onExited: {
            if (asked !== root.words) { if (root.words) go(); return; }
            // A name that starts with it comes first, then whatever is less deep.
            const start = asked.toLowerCase(), score = f => (f.split("/").pop().toLowerCase().startsWith(start) ? 0 : 20) + f.split("/").length;
            root.files = hits.text.split("\n").filter(Boolean).map(f => f.replace(/\/$/, "")).sort((a, b) => score(a) - score(b) || a.length - b.length).slice(0, 6);
        }
    }

    // ---- AppImages. They are apps too, but nothing lists them. { path, name, note }

    property var files_: []
    // One that was added to the launcher is an app like any other, and isn't listed a second time.
    readonly property var images: { const known = new Set(); for (const a of DesktopEntries.applications.values) for (const w of a.command) known.add(w); return files_.filter(i => !known.has(i.path)); }
    function look(): void { if (!files_.length || Date.now() - looked > 5000) scan.running = true; }
    property real looked: 0
    Process {
        id: scan
        running: true
        command: ["timeout", "4", "fdfind", "--no-ignore", "--ignore-case", "--extension", "appimage", "--type", "f", "--max-depth", "5", "--exclude", "node_modules", "--exclude", "build", "--color", "never", ".", root.home]
        stdout: StdioCollector { id: found }
        onExited: {
            root.looked = Date.now();
            // "Modrinth App_0.23.1_amd64.appimage" is Modrinth App, 0.23.1
            root.files_ = found.text.split("\n").filter(Boolean).map(path => {
                const file = path.split("/").pop().replace(/\.appimage$/i, ""), name = file.replace(/[-_ .]+(v?\d|linux|x86|x64|amd64|aarch64|arm64).*$/i, "");
                return { path, icon: "", name: name[0].toUpperCase() + name.slice(1), note: ["AppImage", file.match(/\d+(\.\d+)+/)?.[0]].filter(Boolean).join(" ") };
            });
            faces.exec([Quickshell.env("HOME") + "/.local/bin/desk-store", "faces", ...root.files_.map(i => i.path)]);
        }
    }
    // The picture inside each. bin/desk-store takes it out once, and keeps it.
    Process {
        id: faces
        stdout: StdioCollector {
            onStreamFinished: {
                const at = new Map(text.split("\n").filter(Boolean).map(l => l.split("\t")));
                if (at.size) root.files_ = root.files_.map(i => Object.assign({}, i, { icon: at.get(i.path) ?? "" }));
                Apps.draw();
            }
        }
    }

    // ---- programs, to tell a command from a question

    property var programs: ({})
    Process {
        running: true
        command: ["zsh", "-c", "print -rl -- ${(k)commands} ${(k)builtins}"]
        stdout: StdioCollector { onStreamFinished: { const all = {}; for (const name of text.split("\n")) all[name] = true; root.programs = all; } }
    }
}
