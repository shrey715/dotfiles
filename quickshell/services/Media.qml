pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs

Singleton {
    id: root
    // With Plasma Integration a browser shows up twice: by itself, and once more with the cover and the length. Only that one counts.
    readonly property var players: {
        const all = [...Mpris.players.values], full = p => /plasma-browser/.test(p.dbusName), apps = all.filter(full).map(p => p.desktopEntry);
        return all.filter(p => full(p) || !apps.includes(p.desktopEntry));
    }
    // Paused, it stays the one that played last, or play would start another app.
    readonly property MprisPlayer going: players.find(p => p.isPlaying) ?? null
    property MprisPlayer last: null
    onGoingChanged: if (going) last = going
    readonly property MprisPlayer player: going ?? (players.includes(last) ? last : players[0] ?? null)
    readonly property bool playing: player?.isPlaying ?? false
    // The bar keeps its buttons for a while after a pause.
    readonly property bool fresh: rest.running && player !== null
    onPlayingChanged: if (playing) rest.stop(); else if (player) rest.restart()
    Timer { id: rest; interval: 300000 }
    readonly property string title: player?.trackTitle ?? ""
    readonly property string cover: /^(file|https|data):/.test(player?.trackArtUrl ?? "") ? player.trackArtUrl : ""
    readonly property real progress: player?.lengthSupported && player.length > 0 ? Math.min(1, player.position / player.length) : 0

    // Players change the title, artist and picture one after the other.
    onTitleChanged: if (title && Ui.settled) news.restart()
    property bool held: false        // the pointer is on the buttons in the bar, and the next song shouldn't push them away
    Timer { id: news; interval: 350; onTriggered: if (root.playing && !root.held) Ui.show({ kind: "track" }, 3200) }

    // Players don't announce every position change, so ask while playing and something shows it.
    property int watchers: 0
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.playing && root.watchers > 0; onTriggered: root.player.positionChanged() }
}
