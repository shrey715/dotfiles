pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Apps to get, from Flathub, Ubuntu and AppImages. bin/desk-store.rs knows them and installs them. Here is what is shown of that,
// what is installed, and what is on its way.
Singleton {
    id: root
    readonly property string tool: Prefs.home + "/.local/bin/desk-store"
    property bool shown: false
    // What was looked at isn't kept when the window is gone.
    onShownChanged: if (!shown) { lists = {}; app = null; facts = null; words = ""; view = "discover"; }
    property string view: "discover"            // discover, updates, installed, find, or a kind
    property var app: null                      // the one that is open
    property string words: ""
    readonly property var kinds: [["internet", "Internet", Icons.globe], ["sound", "Sound and video", Icons.note], ["pictures", "Pictures", Icons.picture], ["office", "Office", Icons.page], ["code", "Development", Icons.prompt], ["games", "Games", Icons.play], ["learning", "Learning", Icons.sum], ["tools", "Tools", Icons.sliders]]

    // ---- lists

    property var lists: ({})                    // by view
    readonly property var list: lists[view] ?? []
    property bool looking: false
    component Ask: Process { id: ask; property var then; stdout: StdioCollector { onStreamFinished: { let all = null; try { all = JSON.parse(text); } catch (e) {} ask.then(all); } } onExited: destroy() }
    Component { id: asks; Ask {} }
    function tell(args: var, then: var): var { const a = asks.createObject(root, { command: [tool, ...args], then }); a.running = true; return a; }
    function fill(what: string, args: var): void { tell(args, all => { if (!all) return; const next = Object.assign({}, lists); next[what] = all; lists = next; }); }
    property var front: null                    // the first page: heroes, popular, today, stories, and rows
    property real since: 0
    function open(): void { shown = true; refresh(); if (Date.now() - since > 6 * 36e5) { since = Date.now(); tell(["front"], all => { if (all) front = all; }); } }
    // On an app's own color
    function ink(color: string): color { return color && Theme.weight(Qt.color(color)) > 0.55 ? "#101010" : "#ffffff"; }
    function go(to: string): void {
        app = null;
        view = to;
        if (kinds.some(k => k[0] === to) && !lists[to]) fill(to, ["kind", to]);
        if (to === "updates") { Updates.look(); fresh(); }
        if (to !== "find") words = "";
    }
    onWordsChanged: if (words.trim()) late.restart(); else if (view === "find") view = "discover"
    Timer { id: late; interval: 90; onTriggered: { const w = root.words.trim(); if (!w) return; root.tell(["find", w.replace(/^-+/, "")], all => { if (w !== root.words.trim() || !all) return; const next = Object.assign({}, root.lists); next.find = all; root.lists = next; root.view = "find"; root.app = null; }); } }

    // ---- one app

    property var facts: null                    // { text, size, may } of the source that is chosen
    property int source: 0
    function show(it: var): void { app = it; source = Math.max(0, it.from.findIndex(f => has(f))); learn(); }
    function learn(): void { facts = null; const it = app, f = it?.from[source]; if (!f || f.kind === "image") return; tell(["about", f.kind, f.id], all => { if (app === it && it.from[source] === f) facts = all; }); }
    function pick(i: int): void { source = i; learn(); }

    // ---- what is here

    property var have: ({ flatpak: {}, apt: {}, images: [] })
    function refresh(): void { tell(["have"], all => { if (all) have = all; }); }
    function has(from: var): bool { return !!from && from.id in (have[from.kind] ?? {}); }
    function here(it: var): var { return it?.from.find(f => has(f)) ?? null; }
    function start(from: var): void { const e = DesktopEntries.byId(from.desk) ?? DesktopEntries.heuristicLookup(from.desk); if (e) Launch.entry(e, null); else if (from.kind === "flatpak") Launch.app(["flatpak", "run", from.id], from.id, ""); }

    // ---- coming and going: each has the key "flatpak:org.gimp.GIMP", for example

    property var jobs: ({})                     // key -> { part, text }
    property var wrong: ({})                    // key -> why it didn't work
    function note(key: string, value: var): void { const next = Object.assign({}, jobs); if (value) next[key] = value; else delete next[key]; jobs = next; }
    component Work: Process {
        id: work
        property string key
        property string name
        property bool goes: false
        property string error: ""
        property var then: null
        stdout: SplitParser { onRead: line => { let said; try { said = JSON.parse(line); } catch (e) { return; } if (said.part !== undefined) root.note(work.key, { part: said.part, text: said.text || root.jobs[work.key]?.text || "" }); if (said.error !== undefined) work.error = said.error; } }
        onExited: code => {
            root.note(work.key, null);
            root.refresh();
            const next = Object.assign({}, root.wrong); if (code && work.error) next[work.key] = work.error; else delete next[work.key]; root.wrong = next;
            if (code && work.error) Ui.show({ kind: "words", icon: Icons.box, text: work.name + ": " + work.error, alert: true }, 6000);
            else if (!code) Ui.show({ kind: "words", icon: Icons.check, text: work.name + (work.goes ? " removed" : " installed") }, 2600);
            work.then?.(code);
            work.destroy();
        }
    }
    Component { id: works; Work {} }
    // It goes on when this shell starts again, in a group of its own.
    function run(key: string, name: string, args: var, goes: bool, then: var): void {
        if (jobs[key]) return;
        note(key, { part: 0, text: goes ? "Removing" : "Waiting" });
        works.createObject(root, { key, name, goes, then, command: Jobs.apart([tool, ...args]) }).running = true;
    }
    // apt may bring or take other packages, so it is asked first, and you are asked when it does.
    property var sure: null                     // { title, note, add, gone, yes, bad, run }
    function add(name: string, from: var): void {
        const key = from.kind + ":" + from.id, go = () => run(key, name, ["add", from.kind, from.id], false, null);
        if (from.kind !== "apt") return go();
        note(key, { part: 0, text: "Checking" });
        tell(["plan", "add", "apt", from.id], plan => { note(key, null); if (!plan || !plan.gone.length) return go(); sure = { title: "Installing " + name + " removes other packages", note: plan.kept ? plan.kept + " is needed by this desktop, so this can't be done." : "", gone: plan.gone, add: [], yes: plan.kept ? "" : "Install", bad: true, run: go }; });
    }
    function drop(name: string, from: var): void {
        const key = from.kind + ":" + from.id, go = () => run(key, name, ["del", from.kind, from.id], true, null);
        if (from.kind !== "apt") { sure = { title: "Remove " + name + "?", note: "Your files and its settings stay.", gone: [], add: [], yes: "Remove", bad: true, run: go }; return; }
        tell(["plan", "del", "apt", from.id], plan => { if (!plan) return; const more = plan.gone.filter(p => p !== from.id); sure = { title: "Remove " + name + "?", note: plan.kept ? plan.kept + " would go as well, and this desktop needs it. So this can't be done." : more.length ? "These go with it:" : "Your files and its settings stay.", gone: more, add: [], yes: plan.kept ? "" : "Remove", bad: true, run: go }; });
    }

    // ---- AppImages

    property var newer: []                      // { file, name, state, version, size, why }
    property bool checking: false
    readonly property int count: newer.filter(n => n.state === "newer").length + Updates.count
    property real asked: 0
    function fresh(): void { if (checking || Date.now() - asked < 6e5) return; checking = true; tell(["fresh"], all => { checking = false; asked = Date.now(); newer = all ?? []; }); }
    function renew(it: var): void { run("image:" + it.file, it.name, ["renew", it.file], false, code => { if (!code) newer = newer.filter(n => n.file !== it.file); }); }
    function shed(it: var): void { sure = { title: "Remove " + it.name + "?", note: "The AppImage goes to the trash.", gone: [], add: [], yes: "Remove", bad: true, run: () => { run("image:" + it.file, it.name, ["del", "image", it.file], true, () => { Jobs.trash([it.file]); again.restart(); }); } }; }
    Timer { id: again; interval: 900; onTriggered: root.refresh() }

    // ---- a file somebody wants to install (store/Install.qml)

    property string file: ""
    property var about: null                    // what it is
    property string problem: ""
    function look(path: string): void {
        file = path;
        about = null;
        problem = "";
        const at = path;
        const a = asks.createObject(root, { command: [tool, "look", path], then: all => { if (file !== at) return; if (!all || all.error) problem = all?.error ?? "This file can't be read"; else about = all; } });
        a.running = true;
        then = null;
        if (/\.deb$/i.test(path)) tell(["plan", "add", "deb", path], plan => { if (file === at) then = plan; });
    }
    property var then: null                     // what apt would do with it
}
