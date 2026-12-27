pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs

// Screenshots of a frozen screen. The picture is taken first, and choosing happens on it. Videos start from the same
// place (services/Record.qml makes them).
Singleton {
    id: root
    property bool on: false
    property var windows: []      // of the moment the picture was taken
    property string screen: ""    // the one with the selection
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    property bool video: false
    property string what: "area"  // area, window, screen
    property var options: ({ timer: 0, sound: "system", rate: 60, pointer: true })
    function set(name: string, value: var): void { options = Object.assign({}, options, { [name]: value }); memory.setText(JSON.stringify(options)); }
    FileView { id: memory; path: Quickshell.statePath("capture.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.options = Object.assign({}, root.options, JSON.parse(text())); } catch (e) {} } }

    // The picture that is being drawn on, and its size
    property string editing: ""
    property size page: Qt.size(0, 0)

    function picture(name: string): string { return folder + "/shot-" + name + ".png"; }
    function start(): void { if (!on && !take.running && !editing) { video = false; what = "area"; take.running = true; } }
    function film(): void { if (Record.on) return Record.stop(); if (!on && !take.running && !editing) { video = true; what = "area"; take.running = true; } }
    function cancel(): void { on = false; clean.running = true; }

    // x, y, w and h are in pixels of the picture. `how` is copy, save or edit.
    function finish(name: string, x: int, y: int, w: int, h: int, how: string): void {
        on = false;
        const job = { name, x, y, w, h, how };
        if (options.timer > 0) return wait.begin(job);
        cutting(job);
    }
    function cutting(job: var): void {
        cut.how = job.how;
        cut.command = ["sh", "-c", `
            set -e; cd "$XDG_RUNTIME_DIR"
            magick "$1" -crop "$4x$5+$2+$3" +repage png24:shot.cut.png
            rm -f shot-*.png
            [ "$6" = edit ] || exec sh -c "$7" put "$6" shot.cut.png
            magick identify -format '%w %h' shot.cut.png
        `, "shot", picture(job.name), job.x, job.y, job.w, job.h, job.how, put];
        cut.running = true;
    }
    // Copies a picture, keeps it if asked to, and takes the working copy away.
    readonly property string put: `
        set -e
        if [ "$1" = save ]; then dir="$(xdg-user-dir PICTURES)/Screenshots"; mkdir -p "$dir"; out="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"; cp "$2" "$out"; else out="$2"; fi
        wl-copy --type image/png < "$2"
        if [ "$1" = save ]; then notify-send -a Screenshot -i "$out" "Saved and copied" "$(basename "$out")"; else notify-send -a Screenshot -t 2500 "Copied"; fi
        rm -f "$2"
    `

    // What the editor made. The picture without the marks is gone then, so nothing hidden can be found again.
    function done(how: string): void {
        const file = editing;
        editing = "";
        if (how) Quickshell.execDetached(["sh", "-c", put, "put", how, file]);
        else Quickshell.execDetached(["rm", "-f", file]);
    }

    // With a timer the screen is shown again, and the picture is taken when the time is up.
    Timer {
        id: wait
        property var job: null
        property int left: 0
        interval: 1000
        repeat: true
        triggeredOnStart: false
        function begin(what: var): void { job = what; left = root.options.timer; say(); restart(); }
        function say(): void { Ui.show({ kind: "words", icon: Icons.hourglass, text: "Screenshot in " + left }, 1500); }
        onTriggered: {
            left--;
            if (left > 0) return say();
            stop();
            Ui.toast = null;
            again.restart();
        }
    }
    // A moment for the message to go away
    Timer { id: again; interval: 450; onTriggered: { late.command = ["grim", "-l", "0", "-o", wait.job.name, root.picture(wait.job.name)]; late.running = true; } }
    Process { id: late; onExited: root.cutting(wait.job) }

    Process {
        id: take
        command: ["sh", "-c", 'for o in "$@"; do grim -l 0 -o "$o" "$XDG_RUNTIME_DIR/shot-$o.png" & done; hyprctl monitors -j; echo =; hyprctl clients -j; wait', "take", ...Quickshell.screens.map(s => s.name)]
        stdout: StdioCollector {
            onStreamFinished: {
                const [screens, clients] = text.split(/^=$/m).map(part => JSON.parse(part)), spaces = screens.map(s => s.activeWorkspace.name);
                // Floating ones lie on top, then the ones used last.
                root.windows = clients.filter(c => spaces.includes(c.workspace.name)).sort((a, b) => b.floating - a.floating || a.focusHistoryID - b.focusHistoryID);
                root.screen = "";
                root.on = true;
            }
        }
    }
    Process {
        id: cut
        property string how
        stdout: StdioCollector {
            onStreamFinished: {
                if (cut.how !== "edit") return;
                const [w, h] = text.trim().split(" ").map(Number);
                if (!w) return;
                root.page = Qt.size(w, h);
                root.screen = Hyprland.focusedMonitor?.name ?? "";
                root.editing = root.folder + "/shot.cut.png";
            }
        }
    }
    Process { id: clean; command: ["sh", "-c", 'rm -f "$XDG_RUNTIME_DIR"/shot-*.png'] }
}
