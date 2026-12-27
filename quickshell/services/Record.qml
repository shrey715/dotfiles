pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Videos of the screen, made by wf-recorder. It runs as a service of its own, so a video goes on when the shell
// restarts, and the shell finds it again.
Singleton {
    id: root
    property bool on: false
    property double since: 0
    property string file: ""
    property bool can: false          // is wf-recorder there?
    property int seconds: 0
    readonly property string time: { const two = n => String(n).padStart(2, "0"), h = Math.floor(seconds / 3600); return (h ? h + ":" : "") + two(Math.floor(seconds / 60) % 60) + ":" + two(seconds % 60); }
    Timer { interval: 500; repeat: true; triggeredOnStart: true; running: root.on; onTriggered: root.seconds = Math.max(0, Math.floor((Date.now() - root.since) / 1000)) }
    function look(): void { find.running = true; }

    // `area` is "x,y wxh" over all screens. Without one it is the whole of `screen`.
    function start(screen: string, area: string, o: var): void {
        if (on || go.running) return;
        go.command = ["sh", "-c", `
            dir="$(xdg-user-dir VIDEOS)/Recordings"; mkdir -p "$dir"; file="$dir/$(date +%Y-%m-%d_%H-%M-%S).mp4"
            screen=$1 area=$2 sound=$3 rate=$4; set -- -f "$file" -r "$rate"
            if [ -n "$area" ]; then set -- "$@" -g "$area"; else set -- "$@" -o "$screen"; fi
            case $sound in
                system) set -- "$@" "--audio=$(pactl get-default-sink).monitor" ;;
                mic) set -- "$@" "--audio=$(pactl get-default-source)" ;;
            esac
            # The graphics chip does the work where it can. Its sizes have to be even, which wf-recorder sees to.
            card=/dev/dri/renderD128
            if [ -r $card ] && ffmpeg -v error -init_hw_device vaapi=v:$card -f lavfi -i color=s=320x240:d=0.1 -vf format=nv12,hwupload -c:v h264_vaapi -f null - 2> /dev/null; then set -- "$@" -c h264_vaapi -d $card; else set -- "$@" -x yuv420p; fi
            systemctl --user reset-failed screen-video 2> /dev/null
            systemd-run --user --quiet --collect --unit=screen-video --description="$file" -p KillSignal=SIGINT -p TimeoutStopSec=15 "$(command -v wf-recorder)" "$@"
        `, "record", screen, area, o.sound, String(o.rate)];
        go.running = true;
    }
    function stop(): void { if (on) Quickshell.execDetached(["systemctl", "--user", "stop", "screen-video"]); }

    Process { id: go; onExited: code => { if (code) root.failed(); else root.look(); } }
    function failed(): void { Ui.show({ kind: "words", icon: Icons.film, text: can ? "Recording failed" : "wf-recorder is not installed", alert: true }, 3500); }
    // Is there one, since when, and where does it go?
    Process {
        id: find
        running: true
        command: ["sh", "-c", 'command -v wf-recorder > /dev/null && echo yes || echo no; systemctl --user show screen-video -p MainPID -p ActiveState -p Description; date -d "$(systemctl --user show screen-video -p ActiveEnterTimestamp --value)" +%s 2> /dev/null']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n"), value = name => lines.find(l => l.startsWith(name + "="))?.slice(name.length + 1) ?? "";
                root.can = lines[0] === "yes";
                const pid = Number(value("MainPID"));
                if (!/^activ/.test(value("ActiveState")) || !pid) return;
                root.file = value("Description");
                root.since = Number(lines[lines.length - 1]) * 1000 || Date.now();
                root.on = true;
                follow.command = ["tail", "--pid=" + pid, "-f", "/dev/null"];
                follow.running = true;
            }
        }
    }
    // Ends when the recorder does, whoever stopped it.
    Process { id: follow; onExited: { root.on = false; end.command = ["sh", "-c", 'sleep 0.3; [ -s "$1" ]', "end", root.file]; end.running = true; } }
    Process {
        id: end
        onExited: code => {
            if (code) return root.failed();
            const file = root.file;
            Ui.show({ kind: "words", icon: Icons.film, text: "Recording saved", choice: "Show", run: () => Launch.app(["thunar", file], "", "") }, 6000);
        }
    }
}
