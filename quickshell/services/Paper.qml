pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The wallpaper that hangs now. It is a link, so that everything that shows it can use one name.
Singleton {
    id: root
    property string now: ""
    Process { running: true; command: ["readlink", "-f", Prefs.home + "/.config/wallpaper.jpg"]; stdout: StdioCollector { onStreamFinished: root.now = text.trim() } }
    function hang(path: string): void {
        now = path;
        hung();
        Quickshell.execDetached(["sh", "-c", 'ln -sfn "$1" ~/.config/wallpaper.jpg', "hang", path]);
        spread(path);
    }
    // On every screen, except the ones with a picture of their own.
    // desk/Dissolve.qml shows the change, and has it hung then.
    function spread(path: string): void {
        for (const s of Quickshell.screens) { const file = Prefs.now.wallScreens[s.name] || path; if (Prefs.now.wallFade && Prefs.now.pace > 0 && !Game.on) turned(s.name, file); else show(s.name, file); }
    }
    signal hung
    signal turned(monitor: string, file: string)
    function show(monitor: string, file: string): void { Quickshell.execDetached(["hyprctl", "hyprpaper", "wallpaper", `${monitor},${file},cover`]); }
}
