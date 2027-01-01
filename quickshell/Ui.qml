pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

// What is open, and the short messages the middle notch shows by itself.
Singleton {
    id: root

    property string open: ""      // overview, hub, launcher, control, leave
    property bool keyed: false    // with the keyboard. Who does that knows what comes, so it is there at once
    property int way: 0           // which way to leave is chosen first
    property int tab: 0           // inside the network page
    property bool past: false     // the panel behind the clock shows what came in the last 24 hours
    onOpenChanged: if (open !== "hub" && open !== "") past = false
    function history(): void { past = true; if (open !== "hub") toggle("hub", ""); }
    property var tray: null       // the app whose menu is open
    property string page: ""      // inside control: wifi or bluetooth
    property string screen: ""
    property var toast: null      // { kind, ... }
    // The last message of each kind. It stays while its view fades out.
    property var level: null
    property var words: null
    property var gauge: null
    property var notice: null
    onToastChanged: {
        if (toast?.kind === "level") level = toast;
        else if (toast?.kind === "words") words = toast;
        else if (toast?.kind === "gauge") gauge = toast;
        else if (toast?.kind === "notification") notice = toast;
    }

    // Something that has to be ended first. Hot corners and Alt + Tab wait until then, and hypr/still.lua does the rest.
    readonly property bool held: open === "arrange" || Shot.on || Shot.editing !== "" || Dropper.backdrop
    readonly property string here: Hyprland.focusedMonitor?.name ?? ""

    property var carry: null         // an app on its way out of the dock: { icon, x, y, screen }
    property var tip: null           // the parts/Tip.qml under the pointer

    function toggle(name: string, on: string): void {
        const where = on || here;
        if (open === name && screen === where) return close();
        page = "";
        screen = where;
        keyed = pressed;
        open = name;
        toast = null;
    }
    property bool pressed: false
    function press(name: string): void { pressed = true; toggle(name, ""); pressed = false; }
    // Something new lies in the layer of the widgets, and they have to come to the front of it again.
    signal under()
    // The wallpapers, or with 1 the presets
    property int shelf: 0
    function browse(what: int): void { shelf = what; open = ""; toggle("walls", ""); }
    // The overview of all workspaces, or with "windows" of the one you are on. Asking for the other one goes there.
    function survey(what: string, on: string): void {
        if (open !== "overview" || screen !== (on || here) || page === what) toggle("overview", on);
        if (open === "overview") page = what;
    }
    function leave(first: int, on: string): void { way = first; toggle("leave", on); }
    // The last press on the bar, the dock or a widget (parts/PressWatch.qml). A panel grows from there. And a menu can be used in
    // one movement: press, slide to what you want, let go (parts/MenuTouch.qml).
    property point spot
    property point finger
    property var holder: null            // the window it is in
    property bool down: false            // a button of the pointer is
    property bool sliding: false
    property bool inMenu: false          // that is an ordinary click
    signal fingerDown
    signal fingerMoved
    signal fingerUp
    // Straight to a page of the control panel. The page is known before the panel is made, so only that is seen.
    function visit(name: string, on: string): void {
        page = name;
        screen = on || here;
        keyed = false;
        open = "control";
        toast = null;
    }
    // The top bar, the desktop and the dashboard can be arranged by dragging.
    function arrange(what: string, on: string): void { open = ""; page = what; screen = on || here; open = "arrange"; toast = null; }
    // Opens the launcher with something typed already.
    property string typed: ""
    function ask(name: string): void { typed = name + " "; open = ""; toggle("launcher", ""); }
    // The page stays as it is, because it can still be seen while the panel closes.
    function close(): void { open = ""; }

    function show(message: var, time: int): void {
        // A volume change is already visible in the open panel.
        if (open && message.kind !== "notification")
            return;
        // Don't let a volume change cut a notification short.
        if (toast?.kind === "notification" && message.kind !== "notification")
            return;
        toast = message;
        if (!open)
            screen = here;
        hide.interval = time;
        hide.restart();
    }
    function hold(held: bool): void {
        if (held) hide.stop();
        else if (toast) hide.restart();
    }
    Timer { id: hide; onTriggered: root.toast = null }

    // Services report their state when they start. That isn't news.
    property bool settled: false
    Timer { running: true; interval: 2500; onTriggered: root.settled = true }
}
