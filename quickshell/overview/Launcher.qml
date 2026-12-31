pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Type to find an app, a command of yours, a setting or a file, to work something out, or to search the web.
// Ctrl + Enter runs it in a terminal, and so does starting with >.
Item {
    id: root
    readonly property string typed: input.text
    readonly property int tall: 54
    readonly property int most: 7
    signal closed
    // The first row stays chosen while better ones come in, until you go to another.
    property bool steered: false
    onResultsChanged: Qt.callLater(() => { if (!steered) list.currentIndex = 0; })
    // The pointer chooses a row once it moves, not because the window opened under it.
    property var rest: null
    function moved(at: point): bool { if (!rest) { rest = at; return false; } return Math.abs(at.x - rest.x) + Math.abs(at.y - rest.y) > 4; }

    // Until you type there is a grid of all apps.
    readonly property bool browsing: typed === ""
    // How often each thing was opened, and the apps opened last. What you use most comes first.
    property var uses: ({})
    FileView { id: memory; path: Quickshell.statePath("launcher.json"); printErrors: false; blockLoading: true; onLoaded: { try { root.uses = JSON.parse(text()); } catch (e) {} } }

    // The same row for the same thing, so rows can move instead of being made again.
    property var made: ({})
    function row(key: string, make: var): var { return made[key] ?? (made[key] = Object.assign(make(), { key, group: sections[key.split(":")[0]] ?? "" })); }
    // What kind of thing it is. Results stand in sections, and the one with the best of them comes first.
    readonly property var sections: ({ app: "Apps", image: "Apps", tool: "Actions", command: "Commands", settings: "Settings", setting: "Settings", run: "Web and terminal", web: "Web and terminal", file: "Files", folder: "Folders", sum: "Result", note: "Notes", clock: "Clock" })
    readonly property int gap: 32               // the room of a section's name
    function heads(rows: var): int { let n = 0, was = ""; for (const r of rows) if (r.group !== was) { n++; was = r.group; } return n; }

    function rank(name: string, more: string, words: string): int {
        const n = name.toLowerCase();
        if (n === words) return 0;
        if (n.startsWith(words)) return 1;
        if (n.split(/[\s.-]+/).some(part => part.startsWith(words))) return 2;
        if (n.includes(words)) return 3;
        return more.toLowerCase().includes(words) ? 4 : -1;
    }
    readonly property var results: {
        const text = typed.trim();
        const line = { key: "run", group: sections.run, title: text.replace(/^>\s*/, "") || "Command", note: "Terminal", glyph: Icons.prompt };
        const site = /^(https?:\/\/\S+|[\w-]+(\.[\w-]+)*\.[a-z]{2,}(\/\S*)?)$/i.test(text) && !Seek.programs[text];
        const web = { key: "web", group: sections.web, title: text, note: site ? "Open" : "Web", glyph: site ? Icons.globe : Icons.search };
        const sum = Seek.asSum(text);
        if (text.startsWith(">")) return [line];
        const jot = /^note\s+(.+)$/i.exec(text);
        if (jot) return [{ key: "note", group: sections.note, title: jot[1], note: "Note", glyph: Icons.page, text: jot[1] }, web];
        const said = /^(timer|alarm)\s+(.+)$/i.exec(text), when = !said ? null : said[1].toLowerCase() === "timer" ? Clocks.time(said[2]) : Clocks.clock(said[2]);
        if (when) return [{ key: "clock", group: sections.clock, title: (when.name || (when.ms ? "Timer" : "Alarm")) + (when.ms ? ", " + Clocks.words(when.ms) : " at " + when.time), note: when.ms ? "Start" : "Set", glyph: when.ms ? Icons.hourglass : Icons.bell, when }, web];
        const [first, ...rest] = text.split(/\s+/), found = [];
        const count = key => uses[key] ?? 0;
        for (const c of Commands.list) {
            const at = !text ? -1 : first === c.name ? 0 : rest.length ? -1 : rank(c.name, c.about ?? "", first.toLowerCase());
            if (at >= 0) found.push({ at, row: row("command:" + c.name + (c.about ?? "") + (c.ask ?? ""), () => ({ title: c.name, note: c.about || c.run, glyph: Icons.prompt, command: c.name, ask: c.ask ?? "" })) });
        }
        for (const a of Apps.list) {
            const at = text ? rank(a.name, [a.genericName, ...a.keywords].join(" "), text.toLowerCase()) : 1;
            if (at >= 0) found.push({ at, row: row("app:" + a.id, () => ({ title: a.name, note: "", picture: Apps.picture(a.icon), entry: a })) });
        }
        for (const i of text ? Seek.images : []) {
            const at = rank(i.name, i.path.split("/").pop(), text.toLowerCase());
            if (at >= 0) found.push({ at, row: row("image:" + i.path, () => ({ title: i.name, note: i.note, glyph: Icons.window, file: i.path })) });
        }
        for (const t of text ? Tools.list : []) {
            const at = rank(t.name, t.words, text.toLowerCase());
            if (at >= 0) found.push({ at, row: row("tool:" + t.name, () => ({ title: t.name, note: t.note ?? "", glyph: t.icon, tool: t })) });
        }
        for (const p of text ? Prefs.parts : []) {
            const at = rank(p.name, p.words, text.toLowerCase());
            if (at >= 0) found.push({ at: Math.max(at, 1), row: row("settings:" + p.name, () => ({ title: p.name, note: "Settings", glyph: Icons.cog, part: p.name })) });
        }
        // Single settings, only by the start of a word of theirs
        const single = text.length > 2 ? Rows.list.map(r => ({ r, at: rank(r.name, "", text.toLowerCase()) })).filter(s => s.at >= 0 && s.at < 3).sort((a, b) => a.at - b.at).slice(0, 5) : [];
        for (const { r, at } of single) found.push({ at: Math.max(at, 1) + 0.5, row: row("setting:" + r.part + r.group + r.name, () => ({ title: r.name, note: r.part + (r.group ? ", " + r.group : ""), glyph: Icons.sliders, row: r })) });
        const rows = found.sort((a, b) => a.at - b.at || count(b.row.key) - count(a.row.key) || a.row.title.localeCompare(b.row.title)).map(f => f.row);
        if (!text) return rows;
        // By section, in the order of their best. No section takes all the room.
        const by = {}, order = [];
        for (const r of rows) { if (!by[r.group]) { by[r.group] = []; order.push(r.group); } if (by[r.group].length < (r.group === "Apps" ? 6 : 4)) by[r.group].push(r); }
        const best = g => Math.min(...found.filter(f => f.row.group === g).map(f => f.at)) - (g === "Apps" ? 0.6 : 0);
        const sorted = [].concat(...order.sort((a, b) => best(a) - best(b)).map(g => by[g]));
        if (sum) return [{ key: "sum", group: sections.sum, title: "", note: "Copy", glyph: Icons.sum }, ...sorted, web];
        // Files come last, so that nothing moves under your finger when they are found.
        const files = Seek.files.filter(f => !/\.appimage$/i.test(f)).map(f => row("file:" + f, () => ({ title: f.split("/").pop(), note: f.slice(Seek.home.length + 1).split("/").slice(0, -1).join("/") || "Home", glyph: /\.[^.\/]+$/.test(f) ? Icons.page : Icons.folder, file: f })));
        return [...sorted, ...(Seek.programs[first] && !site ? [line, web] : [web, line]), ...files.slice(0, 40)];
    }

    readonly property var latest: uses.recent ?? Object.keys(uses).filter(k => k.startsWith("app:")).sort((a, b) => uses[b] - uses[a]).map(k => k.slice(4))
    function count(item: var): void {
        const next = Object.assign({}, uses, { [item.key]: (uses[item.key] ?? 0) + 1 });
        if (item.entry) next.recent = [item.entry.id, ...latest.filter(id => id !== item.entry.id)].slice(0, 12);
        uses = next;
        memory.setText(JSON.stringify(uses));
    }

    function open(item: var): void {
        if (!item) return;
        const text = typed.trim();
        if (item.key === "run") {
            const command = text.replace(/^>\s*/, "");
            if (!command) return;
            closed();
            return Commands.terminal(command);
        }
        if (item.key === "sum") {
            if (!Seek.result) return;
            closed();
            Quickshell.execDetached(["wl-copy", "--", Seek.result]);
            return Ui.show({ kind: "words", icon: Icons.sum, text: Seek.result + " copied" }, 1800);
        }
        if (item.key === "note") {
            closed();
            Notes.add(item.text, -1, -1, Ui.here);
            return Ui.show({ kind: "words", icon: Icons.page, text: "Note added" }, 1600);
        }
        if (item.key === "clock") {
            closed();
            if (item.when.ms) return Clocks.set(item.when.ms, item.when.name);
            Clocks.alarm(item.when.time, item.when.name);
            return Ui.show({ kind: "words", icon: Icons.bell, text: "Alarm at " + item.when.time }, 1800);
        }
        if (item.key === "web") {
            closed();
            return Launch.app(["xdg-open", item.note === "Open" ? text.replace(/^(?!https?:)/, "https://") : "https://www.google.com/search?q=" + encodeURIComponent(text)], "", "");
        }
        if (item.file) { if (item.key.startsWith("image:")) count(item); closed(); return Launch.file(item.file); }
        const words = item.command ? text.split(/\s+/).slice(1).join(" ") : "";
        if (item.ask && !words) { input.text = item.command + " "; return; }
        count(item);
        closed();
        if (item.row) Prefs.point(item.row);
        else if (item.part) Prefs.visit(item.part);
        else if (item.tool) Qt.callLater(item.tool.run);
        else if (item.command) Commands.run(item.command, words);
        else Launch.entry(item.entry, null);
    }

    Component.onCompleted: { Seek.look(); Rows.load(); input.text = Ui.typed; Ui.typed = ""; input.cursorPosition = input.text.length; Qt.callLater(() => input.forceActiveFocus()); }
    // It is made a moment before it is switched on, and something that is off can't take the keyboard.
    onEnabledChanged: if (enabled) input.forceActiveFocus()

    width: browsing ? 920 : 600
    height: browsing ? 646 : 66 + Math.min(most * tall + 60, list.count * tall + heads(results) * gap) + (list.count ? 18 : 0)
    Glide on width { time: 0.24 }
    implicitHeight: height
    Glide on height { time: 0.24 }

    TextInput {
        id: input
        x: 62
        width: parent.width - 88
        height: 66
        verticalAlignment: Text.AlignVCenter
        focus: true
        clip: true
        color: Theme.ink
        selectionColor: Theme.ink
        selectedTextColor: Theme.ground
        font { family: Theme.font; pixelSize: 19 }
        onTextChanged: { Seek.reckon(text); Seek.seek(text); root.steered = false; list.currentIndex = 0; list.positionViewAtBeginning(); }
        Keys.onDownPressed: { if (root.browsing) return grid.item.move(0, 1); root.steered = true; list.incrementCurrentIndex(); }
        Keys.onUpPressed: { if (root.browsing) return grid.item.move(0, -1); root.steered = true; list.decrementCurrentIndex(); }
        Keys.onRightPressed: event => { if (root.browsing) grid.item.move(1, 0); else event.accepted = false; }
        Keys.onLeftPressed: event => { if (root.browsing) grid.item.move(-1, 0); else event.accepted = false; }
        Keys.onTabPressed: { const item = root.results[list.currentIndex]; if (item?.command) text = item.command + " "; }
        Keys.onPressed: event => {
            if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return;
            event.accepted = true;
            if (root.browsing) return grid.item.go(grid.item.chosen);
            root.open(event.modifiers & Qt.ControlModifier ? { key: "run" } : root.results[list.currentIndex]);
        }
        Keys.onEscapePressed: if (text) clear(); else if (!grid.item?.back()) root.closed()

        Label { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Search"; size: 19; color: Qt.alpha(Theme.ink, 0.55) }
        // What a command still wants to know
        Label {
            readonly property var item: root.results[0]
            readonly property string wants: item?.ask && input.text === item.command + " " ? item.ask : ""
            x: input.contentWidth
            anchors.verticalCenter: parent.verticalCenter
            text: wants
            size: 19
            color: Qt.alpha(Theme.ink, 0.45)
        }
    }

    Icon { x: 26; y: 23; path: Icons.search; size: 20; color: Theme.soft }
    Rectangle { x: 12; y: 65; width: parent.width - 24; height: 1; color: Theme.card; border { width: Theme.hair; color: Theme.line } visible: root.browsing || list.count > 0 }

    function launch(entry: var): void { if (entry) open({ key: "app:" + entry.id, title: entry.name, entry }); }
    Loader {
        id: grid
        y: 66
        width: 920
        height: 646 - y - 8
        active: root.browsing || opacity > 0
        opacity: root.browsing ? 1 : 0
        enabled: root.browsing
        Fade on opacity {}
        sourceComponent: AppGrid { recent: root.latest; onOpened: entry => root.launch(entry); onRenamed: input.forceActiveFocus() }
    }

    ListView {
        id: list
        Free { view: list }
        x: 12
        y: 66
        visible: !root.browsing
        width: parent.width - 24
        height: parent.height - y - 12
        clip: true
        model: ScriptModel { values: root.results; objectProp: "key" }
        keyNavigationWraps: true
        // The mark glides from row to row. Kept in sight is the row with the name of its section.
        highlightFollowsCurrentItem: false
        highlight: Rectangle {
            readonly property Item it: list.currentItem
            width: list.width
            y: it ? it.y + it.height - root.tall : 0
            height: root.tall
            radius: Theme.row(18)
            color: Theme.raised
            Glide on y { time: 0.16 }
        }
        onCurrentIndexChanged: Qt.callLater(() => { const it = list.currentItem; if (!it) return; const to = it.y < contentY ? it.y : it.y + it.height > contentY + height ? it.y + it.height - height : -1; if (to >= 0) { roll.to = to; roll.restart(); } })
        NumberAnimation { id: roll; target: list; property: "contentY"; duration: Theme.t(200); easing.type: Easing.OutQuint }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.t(140) } }
        displaced: Transition { NumberAnimation { property: "y"; duration: Theme.t(200); easing.type: Easing.OutQuint } NumberAnimation { property: "opacity"; to: 1; duration: Theme.t(80) } }

        delegate: Item {
            id: item
            required property var modelData
            required property int index
            readonly property bool current: ListView.isCurrentItem
            width: list.width
            readonly property bool first: index === 0 || (root.results[index - 1]?.group ?? "") !== modelData.group
            readonly property int down: first ? root.gap : 0
            height: root.tall + down
            Rectangle { visible: item.first && item.index > 0; x: 8; y: 5; width: parent.width - 16; height: 1; color: Theme.raised }
            Label { visible: item.first; x: 12; y: 12; text: item.modelData.group; size: 12; strong: true; color: Theme.soft }

            Item {
            y: item.down
            width: parent.width
            height: root.tall
            Rectangle {
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
                radius: Theme.r(12)
                color: item.modelData.picture ? "transparent" : item.current ? Theme.ink : Theme.raised
                Image { anchors.fill: parent; visible: !!item.modelData.picture; source: item.modelData.picture ?? ""; sourceSize: Qt.size(68, 68); asynchronous: true }
                Icon { anchors.centerIn: parent; visible: !!item.modelData.glyph; path: item.modelData.glyph ?? ""; size: 17; color: item.current ? Theme.ground : Theme.ink }
                Label { anchors.centerIn: parent; visible: !item.modelData.picture && !item.modelData.glyph; text: item.modelData.title[0]?.toUpperCase() ?? ""; strong: true; color: item.current ? Theme.ground : Theme.ink }
            }
            Label { id: title; x: 58; width: Math.min(implicitWidth, note.text ? 230 : parent.width - 76); anchors.verticalCenter: parent.verticalCenter; text: item.modelData.key === "run" ? root.typed.trim().replace(/^>\s*/, "") || "Command" : item.modelData.key === "web" ? root.typed.trim() : item.modelData.key === "sum" ? Seek.result : item.modelData.title; size: item.modelData.key === "sum" ? 19 : 15; strong: item.current }
            Label { id: note; anchors { left: title.right; leftMargin: 14; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignRight; text: item.modelData.note; size: 12; color: Theme.soft }
            HoverHandler { cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered && root.moved(point.scenePosition)) { root.steered = true; list.currentIndex = item.index; } }
            TapHandler { onTapped: root.open(item.modelData) }
            }
        }
    }
}
