pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The words of the song that plays, line by line, from lrclib.net. It gets the title, the artist and the length, and only
// while something shows the words. What came back is kept in the cache.
Singleton {
    id: root
    property int watchers: 0
    property var lines: []           // { at, text }, in seconds
    property int at: -1              // the one that is sung
    readonly property bool there: lines.length > 0
    readonly property string now: lines[at]?.text ?? ""
    readonly property string next: lines[at + 1]?.text ?? ""

    // Without what players add to a title: "Song - Remastered 2011", "Song (feat. Somebody)"
    function bare(t: string): string { return t.replace(/\s+-\s+[^-]*(remaster|version|edit|mix|live|mono|stereo)[^-]*$/i, "").replace(/\s*[(\[](feat|ft|with|remaster)[^)\]]*[)\]]/gi, "").trim(); }
    readonly property string song: Prefs.now.lyrics && watchers > 0 && Media.title && Media.player?.trackArtist ? [bare(Media.title), Media.player.trackArtist.split(/, | & /)[0]].join("\n") : ""
    onSongChanged: { if (song === had) return; lines = []; at = -1; had = song; wait.restart(); }
    property string had: ""
    // Players change the title, the artist and the length one after the other.
    Timer { id: wait; interval: 700; onTriggered: if (root.song && !ask.running) ask.go() }
    Process {
        id: ask
        property string asked
        function go(): void {
            asked = root.song;
            const [title, artist] = asked.split("\n");
            command = ["sh", "-c", `
                f="\${XDG_CACHE_HOME:-$HOME/.cache}/desktop-lyrics/$(printf '%s' "$1$2" | sha1sum | cut -c1-40)"
                [ -s "$f" ] && exec cat "$f"
                mkdir -p "\${f%/*}"
                curl -sf --max-time 12 --get https://lrclib.net/api/search --data-urlencode "track_name=$1" --data-urlencode "artist_name=$2" -o "$f.new" && mv "$f.new" "$f" && cat "$f"
            `, "lyrics", title, artist];
            running = true;
        }
        stdout: StdioCollector { id: said }
        onExited: {
            if (asked !== root.song) { if (root.song) wait.restart(); return; }
            let all = [];
            try { all = JSON.parse(said.text); } catch (e) {}
            const long = Media.player?.length ?? 0, off = s => long > 0 ? Math.abs(s.duration - long) : 0;
            const best = (Array.isArray(all) ? all : []).filter(s => s.syncedLyrics && off(s) < 8).sort((a, b) => off(a) - off(b))[0];
            root.lines = (best?.syncedLyrics ?? "").split("\n").map(l => /^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/.exec(l)).filter(Boolean).map(m => ({ at: m[1] * 60 + Number(m[2]), text: m[3] }));
            root.look();
        }
    }
    function look(): void {
        const t = (Media.player?.position ?? 0) + 0.2;
        let i = -1;
        while (i + 1 < lines.length && lines[i + 1].at <= t) i++;
        at = i;
    }
    Timer { interval: 250; repeat: true; triggeredOnStart: true; running: root.there && Media.playing && root.watchers > 0; onTriggered: root.look() }
}
