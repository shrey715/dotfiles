pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Takes a color from the screen with hyprpicker, or from the whole wallpaper: overview/Backdrop.qml shows it then.
Singleton {
    id: root
    property bool backdrop: false
    property var then: null
    function pick(done: var): void { start(done, false); }
    function wall(done: var): void { start(done, true); }
    // To the clipboard
    function copy(): void { pick(c => { Quickshell.execDetached(["wl-copy", "--", c]); Ui.show({ kind: "words", icon: Icons.drop, tone: c, text: c + " copied" }, 2600); }); }
    function start(done: var, all: bool): void {
        if (take.running || soon.running) return;
        then = done;
        backdrop = all;
        soon.restart();
    }
    Timer { id: soon; interval: root.backdrop ? 420 : 280; onTriggered: take.running = true }     // whatever was open is gone by then
    Process {
        id: take
        command: ["sh", "-c", "command -v hyprpicker >/dev/null || exit 9; exec hyprpicker -n -l -f hex"]
        stdout: StdioCollector { id: said }
        onExited: code => {
            root.backdrop = false;
            const c = /#[0-9a-f]{6}/i.exec(said.text)?.[0].toLowerCase();
            if (c) root.then?.(c); else if (code === 9) Ui.show({ kind: "words", icon: Icons.drop, text: "hyprpicker is not installed", alert: true }, 3000);
            root.then = null;
        }
    }
}
