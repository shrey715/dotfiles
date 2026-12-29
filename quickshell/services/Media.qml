pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs

Singleton {
    id: root
    // A browser plays under its own name and, with Plasma Integration, once more with the picture and the length. That one goes first.
    readonly property var players: [...Mpris.players.values].sort((a, b) => /plasma-browser/.test(b.dbusName) - /plasma-browser/.test(a.dbusName))
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string cover: /^(file|https|data):/.test(player?.trackArtUrl ?? "") ? player.trackArtUrl : ""
    readonly property real progress: player?.lengthSupported && player.length > 0 ? Math.min(1, player.position / player.length) : 0

    // Players change the title, artist and picture one after the other.
    onTitleChanged: if (title && Ui.settled) news.restart()
    Timer { id: news; interval: 350; onTriggered: if (root.playing) Ui.show({ kind: "track" }, 3200) }

    // Players don't announce every position change, so ask while playing and something shows it.
    property int watchers: 0
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.playing && root.watchers > 0; onTriggered: root.player.positionChanged() }
}
