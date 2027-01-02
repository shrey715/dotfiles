//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs
import qs.commands as Commands
import qs.files as Files
import qs.desk
import qs.dock
import qs.monitor as Monitor
import qs.notches
import qs.overview
import qs.services as Services
import qs.settings as Settings
import qs.store as Shop
import qs.shot

ShellRoot {
    Variants {
        model: Quickshell.screens
        Scope {
            id: one
            required property var modelData
            Reserve { screen: one.modelData }
            Top { screen: one.modelData }
            Dock { screen: one.modelData }
            Desk { screen: one.modelData; monitor: one.modelData.name }
            LazyLoader { active: Services.Prefs.now.marks !== "none"; Marks { screen: one.modelData } }
            LazyLoader { active: Services.Prefs.now.wallWeather !== ""; Falling { screen: one.modelData; monitor: one.modelData.name } }
            Dissolve { screen: one.modelData; monitor: one.modelData.name }
            Edge { screen: one.modelData; monitor: one.modelData.name }
            Assist { screen: one.modelData; monitor: one.modelData.name }
            WindowPopup { screen: one.modelData; monitor: one.modelData.name }
            Corners { screen: one.modelData }
            LazyLoader { active: Services.Uses.list.length > 0 && !Services.Game.on && (Services.Hide.now(Services.Hide.bar(one.modelData), one.modelData) || (Hyprland.monitorFor(one.modelData)?.activeWorkspace?.hasFullscreen ?? false)); Beacon { screen: one.modelData } }
            Found { screen: one.modelData }
            Shot { screen: one.modelData }
            Editor { screen: one.modelData; monitor: one.modelData.name }
            Switcher { screen: one.modelData; monitor: one.modelData.name }
            Overview { screen: one.modelData; monitor: one.modelData.name }
            Leave { screen: one.modelData; monitor: one.modelData.name }
            LazyLoader { active: Services.Dropper.backdrop; Backdrop { screen: one.modelData } }
            LazyLoader {
                id: gallery
                readonly property bool wanted: Ui.open === "walls" && Ui.screen === one.modelData.name
                onWantedChanged: if (wanted) active = true
                Gallery { screen: one.modelData; monitor: one.modelData.name; onGone: Qt.callLater(() => { if (!gallery.wanted) gallery.active = false; }) }
            }
            Finder { screen: one.modelData; monitor: one.modelData.name }
            // Made when it is opened, and gone again once it has faded out
            LazyLoader {
                id: arranging
                readonly property bool wanted: Ui.open === "arrange" && Ui.screen === one.modelData.name
                onWantedChanged: if (wanted) active = true
                Arrange { screen: one.modelData; monitor: one.modelData.name; onGone: Qt.callLater(() => { if (!arranging.wanted) arranging.active = false; }) }
            }
            Permit { screen: one.modelData; monitor: one.modelData.name }
        }
    }

    // These are made when they are opened, and stay for a minute after that.
    component Kept: LazyLoader {
        id: kept
        property bool wanted: false
        property int stay: 60000
        property Timer later: Timer { interval: kept.stay; onTriggered: kept.active = false }
        onWantedChanged: if (wanted) { later.stop(); active = true; } else later.restart()
    }
    // One for each app that asks for files, and gone after that
    Variants { model: Services.Files.lines; Files.Window {} }
    IpcHandler { target: "files"; function open(line: string): void { Services.Files.open(line); } function folder(folder: string): void { Services.Files.show(Services.Files.plain(folder).replace(/(.)\/+$/, "$1"), []); } function reveal(files: string): void { Services.Files.reveal(files.split("\n").filter(Boolean).map(Services.Files.plain)); } function window(folder: string): void { Services.Files.another(folder); } function fresh(): void { Services.Files.another(""); } }
    // The file manager, and how far its jobs are
    Variants { model: Services.Files.windows.map(w => w.id); Files.Manager {} }
    LazyLoader { active: Services.Jobs.list.some(j => j.grown && !j.quiet) && !Services.Files.front; Files.JobsWindow {} }
    LazyLoader { active: Services.Jobs.asking !== null && !Services.Jobs.inside; Files.QuestionWindow {} }
    Kept { wanted: Services.Commands.shown; Commands.Window {} }
    Kept { wanted: Services.Prefs.shown; Settings.Window {} }
    // Apps to get, and what a file is that somebody wants to install
    Kept { wanted: Services.Store.shown; stay: 8000; Shop.StoreWindow {} }
    LazyLoader { active: Services.Store.file !== ""; Shop.Install {} }
    IpcHandler { target: "store"; function open(): void { Ui.close(); Services.Store.open(); } function page(name: string): void { Services.Store.open(); Services.Store.go(name); } function find(words: string): void { Services.Store.open(); Services.Store.words = words; } function look(file: string): void { Services.Store.look(file); } }
    Kept { wanted: Services.Load.shown; Monitor.Window {} }
    IpcHandler { target: "monitor"; function open(): void { Ui.close(); Services.Load.shown = true; } function toggle(): void { Ui.close(); Services.Load.shown = !Services.Load.shown; } }
    IpcHandler {
        target: "commands"
        function open(): void { Ui.close(); Services.Commands.shown = true; }
        function toggle(): void { Ui.close(); Services.Commands.shown = !Services.Commands.shown; }
        // One that asks for something opens the launcher with its name filled in.
        function run(name: string): void { if (Services.Commands.find(name)?.ask) Ui.ask(name); else Services.Commands.run(name, ""); }
    }
    // qs ipc call settings set cursor Bibata-Modern-Classic
    IpcHandler {
        target: "settings"
        function toggle(): void { Ui.close(); Services.Prefs.shown = !Services.Prefs.shown; }
        function open(part: string): void { Ui.close(); Services.Prefs.visit(part); }
        // For the launcher: an empty word in a .desktop file gets lost on the way
        function front(): void { Ui.close(); Services.Prefs.visit(""); }
        function wallpaper(file: string): void { Services.Paper.hang(file, false); }
        function flavor(name: string): void { const f = Services.Flavors.list.find(f => f.name === name); if (f) Services.Flavors.use(f); }
        function set(name: string, value: string): void { if (name in Services.Prefs.standard) Services.Prefs.set(name, typeof Services.Prefs.standard[name] === "string" ? value : JSON.parse(value)); }
    }
    IpcHandler { target: "color"; function pick(): void { Ui.close(); Services.Dropper.copy(); } }
    IpcHandler { target: "sound"; function step(by: int): void { Services.Audio.step(by); } function talk(on: bool): void { Services.Audio.talk(on); } }
    IpcHandler { target: "session"; function menu(): void { Ui.leave(0, ""); } function leave(): void { if (Services.Prefs.now.leaveAsk) Ui.leave(2, ""); else Services.Session.leave("logout"); } }
    // The keys for the light of the screen and of the keyboard
    IpcHandler { target: "light"; function keys(by: int): void { Services.Brightness.step(by); } function screen(by: int): void { Services.Brightness.nudge(by); } }
    // qs ipc call shelf add file:///home/you/a.pdf
    IpcHandler { target: "shelf"; function add(files: string): void { Services.Shelf.add(files.split(/\s+/)); } function toggle(): void { Ui.toggle("shelf", ""); } }
    IpcHandler { target: "phone"; function send(files: string): void { Services.Phones.give(files); } }
    IpcHandler {
        target: "window"
        function menu(x: int, y: int, kind: string): void { Ui.close(); Services.Tasks.menu = { x, y, screen: Ui.here, barred: kind === "bar" }; }
    }
    // The lid and the power button, from Hyprland
    IpcHandler {
        target: "power"
        function lid(state: string): void { Services.Buttons.lid(state === "closed"); }
        function button(): void { Services.Buttons.button(); }
    }
    Component.onCompleted: { Services.Awake.refresh(); Services.Buttons.start(); Services.Usage.start(); Services.Walls.start(); Services.Flavors.start(); Services.Idle.start(); Services.Session.start(); Services.Permit.start(); Services.Game.start(); Services.Saver.start(); Services.Clips.start(); Services.History.start(); Services.Moods.start(); Services.Lamps.start(); Services.Events.start(); Services.Uses.start(); Services.Agenda.start(); Services.Tooth.start(); Services.Record.look(); }
    IpcHandler {
        target: "shot"
        function start(): void { Ui.close(); Services.Shot.start(); }
        function cancel(): void { Services.Shot.cancel(); }
        function video(): void { Ui.close(); Services.Shot.film(); }
    }
    // qs ipc call notch toggle hub|control|overview|launcher|keys
    IpcHandler {
        target: "notch"
        function toggle(name: string): void { Ui.press(name); }
        function browse(what: string): void { Ui.browse(what === "presets" ? 1 : 0); }
        function survey(what: string): void { Ui.survey(what === "windows" ? "windows" : "", ""); }
        function close(): void { Ui.close(); }
        function hide(): void { Services.Hide.flip(); }
        function arrange(what: string): void { Ui.arrange(what, ""); }
        function clear(): void { Services.Notifs.clear(); }
        function history(): void { Ui.history(); }
        function say(icon: string, text: string): void { Ui.show({ kind: "words", icon: Icons[icon] ?? Icons.bell, text }, 1800); }
    }
}
