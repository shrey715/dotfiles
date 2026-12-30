pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Forty bars from cava, 0 to 1. It only runs while music plays and something shows it. It listens to one output,
// so it starts again when that changes, such as when headphones connect, and whenever it stops by itself.
Singleton {
    id: root
    property int watchers: 0
    property var bars: []
    readonly property bool live: Media.playing && watchers > 0
    readonly property string output: Pipewire.defaultAudioSink?.name ?? ""
    onLiveChanged: { if (!live) bars = []; listen.running = live; }
    onOutputChanged: if (listen.running) listen.running = false   // `onExited` starts it with the new one

    Process {
        id: listen
        command: ["sh", "-c", 'conf=$(mktemp); trap "rm -f $conf" EXIT; sed "s/^source.*/source = $2/; s/^framerate.*/framerate = $3/" "$1" > "$conf"; { sleep 1; rm -f "$conf"; } & exec cava -p "$conf"', "listen", Quickshell.shellPath("services/spectrum.conf"), root.output ? root.output + ".monitor" : "auto", Saver.on ? "10" : "24"]
        stdout: SplitParser { onRead: line => { if (root.live) root.bars = line.split(";").filter(v => v !== "").map(v => Number(v) / 100); } }
        onExited: if (root.live) again.start()
    }
    Connections { target: Saver; function onOnChanged(): void { listen.running = false; } }   // `onExited` starts it again
    Timer { id: again; interval: 400; onTriggered: listen.running = root.live }
}
