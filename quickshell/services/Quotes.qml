pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// A quote from api-ninjas.com, while something shows one: a new one each day, or as often as you like. Your key is in a file
// of its own that only you can read. It isn't part of the settings, so it doesn't leave with an exported backup.
Singleton {
    id: root
    property int watchers: 0
    property string text: ""
    property string author: ""
    property real at: 0
    property string problem: ""
    readonly property string file: Quickshell.env("HOME") + "/.config/desktop/api-ninjas"
    property bool keyed: false
    readonly property real every: Prefs.now.quoteEvery * 60000       // 0 is the quote of the day
    readonly property bool old: !text || (every ? clock.date.getTime() - at >= every : new Date(at).toDateString() !== clock.date.toDateString())

    SystemClock { id: clock; enabled: root.watchers > 0; precision: SystemClock.Minutes }
    readonly property bool due: watchers > 0 && keyed && old
    onDueChanged: if (due) next(false)
    Component.onCompleted: look.running = true
    Process { id: look; command: ["test", "-s", root.file]; onExited: code => root.keyed = code === 0 }

    // `other` is for one you asked for: also on a day that has its quote already.
    function next(other: bool): void {
        if (get.running || !keyed) return;
        const kinds = Prefs.now.quoteKind;
        get.command = ["curl", "-sS", "--max-time", "15", "--get", "-H", "@" + file, "-w", "\n%{http_code}",
            "https://api.api-ninjas.com/v2/" + (every || other || kinds ? "randomquotes" : "quoteoftheday"), ...(kinds ? ["--data-urlencode", "categories=" + kinds] : [])];
        get.running = true;
    }
    Process {
        id: get
        stdout: StdioCollector { id: said }
        onExited: {
            const cut = said.text.lastIndexOf("\n"), code = Number(said.text.slice(cut + 1));
            let one;
            try { one = JSON.parse(said.text.slice(0, cut))[0]; } catch (e) {}
            root.problem = one?.quote ? "" : code === 401 || code === 403 || code === 400 ? "The key was refused" : code === 429 ? "No more quotes this month" : "No connection";
            if (!one?.quote) { again.restart(); return; }
            root.text = one.quote.trim();
            root.author = one.author ?? "";
            root.at = Date.now();
            kept.setText(JSON.stringify({ text: root.text, author: root.author, at: root.at }));
        }
    }
    Timer { id: again; interval: 600000; onTriggered: if (root.due) root.next(false) }
    FileView { id: kept; path: Quickshell.statePath("quote.json"); printErrors: false; blockLoading: true; onLoaded: { try { const k = JSON.parse(text()); root.text = k.text ?? ""; root.author = k.author ?? ""; root.at = k.at ?? 0; } catch (e) {} } }

    // The key goes in through the pipe, so that no list of programs shows it.
    function keep(key: string): void { write.key = key.trim(); write.running = true; }
    Process {
        id: write
        property string key
        command: ["sh", "-c", 'umask 077; mkdir -p "${1%/*}"; IFS= read -r key; [ -n "$key" ] && printf "X-Api-Key: %s\\n" "$key" > "$1.new" && mv "$1.new" "$1" || rm -f "$1"', "keep", root.file]
        stdinEnabled: true
        onStarted: { write(key + "\n"); key = ""; }
        onExited: { root.problem = ""; look.running = true; if (root.watchers) root.next(false); }
    }
}
