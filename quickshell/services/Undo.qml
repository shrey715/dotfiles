pragma Singleton

import QtQuick
import Quickshell
import qs

// What you delete goes at once, and can come back for a few seconds. `done` makes it final, and is only needed for what
// can't be put back. A panel that is open shows the way back itself, otherwise the middle notch does.
Singleton {
    id: root
    property var last: null          // { text, back, done }
    readonly property int time: 7000
    property real until: 0
    function offer(text: string, back: var, done: var): void {
        finish();
        last = { text, back, done };
        until = Date.now() + time;
        wait.restart();
        say();
    }
    function take(): void { const it = last; last = null; wait.stop(); it?.back(); }
    function finish(): void { const it = last; last = null; wait.stop(); it?.done?.(); }
    function say(): void { if (last && !Ui.open && until - Date.now() > 1500) Ui.show({ kind: "words", icon: Icons.bin, text: last.text, choice: "Undo", run: () => root.take() }, until - Date.now()); }
    Timer { id: wait; interval: root.time; onTriggered: root.finish() }
    Connections { target: Ui; function onOpenChanged(): void { if (!Ui.open) Qt.callLater(root.say); } }
    Component.onDestruction: finish()
}
