pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Updates of the system and the apps. bin/desk-update does the work on its own, and this reads along, also when the shell
// started again in the middle.
Singleton {
    id: root
    readonly property string helper: Prefs.home + "/.local/bin/desk-update"
    readonly property string log: Quickshell.env("XDG_RUNTIME_DIR") + "/desk-update.log"

    property var plan: null          // { up, add, kept, apps, parts, looked }
    readonly property var items: plan ? [...plan.up, ...plan.add, ...plan.apps.map(a => Object.assign({ app: true }, a))] : []
    readonly property int count: items.length + (plan?.parts ?? 0)
    readonly property real size: items.reduce((sum, i) => sum + (i.size ?? 0), 0)
    readonly property bool looking: ask.running
    function look(): void { if (!busy) ask.running = true; }
    Process { id: ask; command: [root.helper, "plan"]; stdout: StdioCollector { onStreamFinished: { try { root.plan = JSON.parse(text); } catch (e) {} } } }

    // ---- what is going on: ask, lists, get, set, apps, and done or failed at the end

    property string phase: ""
    readonly property bool busy: ["ask", "lists", "get", "set", "apps"].includes(phase)
    property bool check: false       // only looks for new ones
    property real part: 0
    property string text: ""
    property string now: ""          // the package that is being installed
    property var past: []            // and those before it
    property var wrong: []
    property var again: []           // what needs a restart
    function run(only: bool): void {
        if (busy) return;
        clear();
        const what = only ? ["check"] : [plan?.up.length || plan?.add.length ? "system" : "", plan?.apps.length || plan?.parts ? "apps" : ""].filter(Boolean);
        if (!what.length) return;
        ask.running = false;
        phase = "ask";
        check = only;
        Launch.app(["sh", "-c", ': > "$1"; helper=$2; shift 2; exec "$helper" run "$@"', "updates", log, helper, ...what], "desk-update", "");
        late.restart();
    }
    function clear(): void { check = false; phase = text = now = ""; part = 0; past = []; wrong = []; again = []; }
    Timer { id: late; interval: 400; onTriggered: follow.running = true }
    Process {
        id: follow
        command: ["tail", "-n", "+1", "-f", root.log]
        stdout: SplitParser { onRead: line => { try { root.hear(JSON.parse(line)); } catch (e) {} } }
    }
    function hear(it: var): void {
        if (it.check !== undefined) check = it.check;
        if (it.part !== undefined) {
            part = it.part;
            text = it.text;
            if (it.name && it.name !== now) { if (now) past = [...past.filter(n => n !== now), now]; now = it.name; }
            return;
        }
        if (it.phase === undefined) return;
        phase = it.phase;
        part = 0;
        text = "";
        if (busy) return;
        // The end
        follow.running = false;
        wrong = it.wrong ?? [];
        again = it.again ?? [];
        now = "";
        if (check) { check = false; if (phase === "done") phase = ""; look(); return; }
        if (phase === "") { if (!plan) look(); return; }
        if (!Prefs.shown) Ui.show({ kind: "words", icon: phase === "done" ? Icons.check : Icons.bell, alert: phase === "failed", text: phase === "failed" ? "Updates failed" : again.length ? "Updated, restart required" : "Updates installed", choice: "Show", run: () => Prefs.visit("About") }, 8000);
    }
    // Still at work from before this shell started?
    Process {
        running: true
        command: ["sh", "-c", 'p=$(head -1 "$1" 2>/dev/null | grep -o "\\"pid\\": [0-9]*" | grep -o "[0-9]*") && grep -q desk-update "/proc/$p/cmdline"', "alive", root.log]
        onExited: code => { if (code === 0 && !root.busy) follow.running = true; }
    }
}
