pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Your settings. What you changed is in ~/.config/desktop/settings.json, and only that: everything else stays as
// these dotfiles have it. The part Hyprland needs is written to ~/.config/hypr/settings.lua.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string ask: home + "/.local/bin/desk-ask"   // bin/desk-ask.rs: lists of apps, cursors, printers
    readonly property string files: home + "/.local/bin/desk-files"     // the window to pick files, for the shell itself
    property bool shown: false       // the window
    property string part: "Personalization"     // and what it shows
    // Every part of the window, in groups. The words are what the search and the launcher find it by.
    readonly property var parts: [
        { name: "Displays", group: "Devices", words: "monitor display resolution scale mirror rotate refresh color profile icc hdr vrr", keys: ["monitors", "colors"] },
        { name: "Brightness", group: "Devices", words: "backlight keyboard light" },
        { name: "Night light", group: "Devices", words: "warm evening blue", keys: ["nightOn", "nightMode", "nightFrom", "nightTo", "nightWarmth", "nightDay", "nightFade"] },
        { name: "Sound", group: "Devices", words: "speaker microphone volume output input push to talk balance louder lyrics", keys: ["soundNotice", "soundVolume", "soundPlug", "soundStep", "soundMost", "talkKey", "lyrics"] },
        { name: "Mouse & touchpad", group: "Devices", words: "mouse touchpad scroll speed tap click left handed", keys: ["mouseSpeed", "mouseSteady", "mouseNatural", "mouseScroll", "mouseLeft", "middlePaste", "padNatural", "padTap", "padTyping", "padScroll", "padDrag", "padLock", "padFingers", "padMiddle", "devices"] },
        { name: "Keyboard", group: "Devices", words: "layout language repeat caps lock num", keys: ["layouts", "layoutKeys", "superAlone", "capsKey", "keyDelay", "keyRate", "numlock"] },
        { name: "Printers", group: "Devices", words: "print cups" },
        { name: "Network", group: "Connections", words: "wifi vpn wired hotspot airplane" },
        { name: "Bluetooth", group: "Connections", words: "headphones pair" },
        { name: "Phone", group: "Connections", words: "kde connect tablet" },
        { name: "Presets", group: "Appearance", words: "preset theme look style dots survey paper halftone amber mist save", keys: ["presetParts"] },
        { name: "Personalization", group: "Appearance", words: "wallpaper background cursor pointer look theme slideshow", keys: ["boardCards", "wallFade", "wallMode", "wallEvery", "wallMix", "wallNight", "wallScreens", "wallCrops", "wallWeather", "cursor", "cursorSize", "cursorHide", "cursorShake"] },
        { name: "Colors", group: "Appearance", words: "accent theme look black red background text", keys: ["ground", "ink", "tint", "palette", "tintFollows", "depth", "fillOn", "digits", "titles", "iconStyle", "marks", "appLooks", "rgb"] },
        { name: "Shape", group: "Appearance", words: "round roundness corners square radius outline border line", keys: ["round", "roundButtons", "roundRows", "roundPictures", "hair", "lineTone"] },
        { name: "Fonts", group: "Appearance", words: "font text size scale", keys: ["shellFont"] },
        { name: "Animations", group: "Appearance", words: "animation movement speed slide fade", keys: ["pace", "animOpen", "animClose", "animSpaces", "animWindowPace", "animSpacePace", "animOff"] },
        { name: "Widgets", group: "Desktop", words: "tiles desktop arrange grid quote clock columns rows corner", keys: ["quoteEvery", "quoteKind", "deskTiles", "deskSize", "deskGlass", "deskFill", "deskPicture"] },
        { name: "Top bar", group: "Desktop", words: "clock tray status height order hide auto floating tiled dots lights glow", keys: ["barHeight", "barGlass", "barTitle", "barMusic", "barDate", "barSeconds", "barAway", "barAwayFree", "barStay", "barSides", "glowCall", "glowCharge", "glowNotice"] },
        { name: "Dock", group: "Desktop", words: "taskbar pin icons size hide auto floating tiled", keys: ["dockSize", "dockHide", "dockHideFree", "dockStay", "dockGrow", "dockOthers", "dockPreviews", "dockCarry", "dockClick", "dockMiddle", "dockHere"] },
        { name: "Notifications", group: "Desktop", words: "quiet mute do not disturb history", keys: ["noticeTime", "noticePast", "noticeFull", "noticeMuted", "noticeAlways", "quietTimes", "quietMorning", "quietPlan", "quietFrom", "quietTo"] },
        { name: "Weather", group: "Desktop", words: "city place temperature", keys: ["place"] },
        { name: "Calendars", group: "Desktop", words: "events google ical ics appointment reminder", keys: ["remind"] },
        { name: "Windows", group: "Windows", words: "gaps border corners blur shadow focus tiling opacity", keys: ["gapIn", "gapOut", "border", "corner", "blur", "shadow", "dim", "fade", "layout", "follow", "snap", "edges", "edgeSnap", "snapStrip", "snapAssist", "snapLink"] },
        { name: "Title bars", group: "Windows", words: "buttons close minimize maximize titlebar keep above below", keys: ["tbHeight", "tbTitle", "tbAlign", "tbSize", "tbSide", "tbDouble", "tbButtons"] },
        { name: "Window rules", group: "Windows", words: "window rule always workspace floating opacity", keys: ["rules"] },
        { name: "Workspaces", group: "Windows", words: "desktops number name wrap", keys: ["spaceCount", "spaceNames", "spaceAround", "spaceFixed", "spaceSay", "spaceLayouts", "hiddenApps"] },
        { name: "Shortcuts", group: "Controls", words: "keys binds" },
        { name: "Modes", group: "Controls", words: "focus work film evening schedule automatic time wifi app profile routine", keys: ["modes"] },
        { name: "Gestures", group: "Controls", words: "swipe fingers mouse buttons back forward", keys: ["gestures", "buttons"] },
        { name: "Hot corners", group: "Controls", words: "edge overview", keys: ["corners"] },
        { name: "Power", group: "System", words: "lock and sleep dim screen timeout suspend lid button battery charge game mode", keys: ["idleKeys", "idleDim", "idleLock", "idleOff", "idleSleep", "lid", "powerKey", "onBattery", "onPower", "powerSplit", "acDim", "acLock", "acOff", "acSleep", "lowWarn", "lowAt", "lowDo", "pauseMusic", "saveEffects", "gameAuto"] },
        { name: "Screen time", group: "System", words: "usage apps hours day week", keys: ["screenTime"] },
        { name: "Startup & session", group: "System", words: "startup autostart session restore script", keys: ["leaveAsk", "restoreApps"] },
        { name: "Default apps", group: "System", words: "browser open with hidden launcher", keys: ["appsHidden"] },
        { name: "Files and privacy", group: "System", words: "folders downloads recent history flatpak permission clipboard screen record capture", keys: ["keepClips", "askRecord"] },
        { name: "Encrypted folders", group: "System", words: "vault password secret private gocryptfs lock", keys: ["vaultIdle"] },
        { name: "Firewall", group: "System", words: "network security ufw ports block allow ssh" },
        { name: "Region & language", group: "System", words: "date time zone clock language format week", keys: ["clock24", "weekStart"] },
        { name: "Accessibility", group: "System", words: "zoom magnifier color blind invert gray motion", keys: ["filter"] },
        { name: "Backup", group: "System", words: "reset default export import restore changed" },
        { name: "Account", group: "System", words: "user picture password account name greeting", keys: ["callMe"] },
        { name: "About", group: "System", words: "update version hardware computer" }
    ]
    property var row: null           // the one setting to show there (services/Rows.qml)
    function point(to: var): void { row = to; visit(to.part); }
    function visit(name: string): void { if (name) part = name; shown = true; }
    readonly property var standard: ({
        ground: "#000000", ink: "#f4f4f2", tint: "#f2383c",
        round: 0.75, roundButtons: 1, roundRows: 0.4, roundPictures: 0.3, hair: 0, lineTone: "", fillOn: true, digits: "dots", marks: "none", palette: "", depth: 1, titles: "dots", shellFont: "", deskFill: "", presetParts: ["colors", "style", "widgets", "bar", "windows", "wallpaper"],
        cursor: "Bibata-Modern-Ice", cursorSize: 24, cursorHide: 5, cursorShake: true,
        mouseSpeed: 0, mouseSteady: false, mouseNatural: false, mouseScroll: 1, mouseLeft: false, middlePaste: true,
        padNatural: true, padTap: true, padTyping: true, padScroll: 1, padDrag: true, padLock: false, padFingers: true, padMiddle: false,
        layouts: [{ layout: "us", variant: "", name: "English (US)" }], layoutKeys: "grp:alt_shift_toggle", capsKey: "", superAlone: true, keyDelay: 600, keyRate: 25, numlock: false,
        gapIn: 4, gapOut: 10, border: 2, corner: 10, blur: true, shadow: true, dim: false, fade: 1, pace: 1, layout: "dwindle", follow: 1, snap: true, edges: true,
        deskTiles: [
            { kind: "clock", x: 0, y: -3, w: 2, h: 1 }, { kind: "weather", x: 2, y: -3, w: 2, h: 1 },
            { kind: "music", x: 0, y: -2, w: 2, h: 1 }, { kind: "date", x: 2, y: -2, w: 1, h: 1 }, { kind: "picture", x: 3, y: -2, w: 1, h: 1 },
            { kind: "system", x: 0, y: -1, w: 2, h: 1 }, { kind: "sound", x: 2, y: -1, w: 2, h: 1 }
        ], deskSize: 1, deskGlass: 0.72, deskPicture: "", boardCards: ["today", "weather", "system", "network", "music"],
        callMe: "", quoteEvery: 0, quoteKind: "",
        noticeTime: 5.5, noticePast: true, noticeFull: false, noticeMuted: [], noticeAlways: [],
        quietTimes: [30, 60, 180], quietMorning: "08:00", quietPlan: false, quietFrom: "22:00", quietTo: "07:00",
        corners: {},
        barHeight: 36, barGlass: 1, barTitle: true, barMusic: true, barDate: "ddd d", barSeconds: false, barAway: "never", barAwayFree: "never", barStay: 0.6,
        barOrder: ["privacy", "tray", "shelf", "awake", "drives", "phone", "bluetooth", "vpn", "network", "layout", "brightness", "sound", "battery", "power"], barHide: [], barSides: null,
        glowCall: true, glowCharge: true, glowNotice: false, dotCamera: true, dotMic: true, dotScreen: true, dotPlace: true,
        tbHeight: 38, tbTitle: true, tbAlign: "center", tbSize: 11, tbSide: "right", tbDouble: "maximize", tbButtons: ["close", "maximize", "minimize", "above", "menu"],
        tintFollows: true, screenTime: true, lyrics: true, wallFade: true, wallMode: "one", wallEvery: 30, wallMix: true, wallNight: "", wallScreens: {}, wallCrops: {}, wallWeather: "",
        rules: [], edgeSnap: true, snapStrip: true, snapAssist: true, snapLink: true, gestures: {}, buttons: {}, devices: {},
        spaceCount: 4, spaceNames: {}, appFolders: [], appsHidden: [], rgb: false, modes: [{ id: "focus", name: "Focus", icon: "bell", by: "", set: { quiet: true } }, { id: "films", name: "Films", icon: "film", by: "", set: { quiet: true, awake: true } }], spaceAround: false, spaceFixed: false, spaceSay: false, spaceLayouts: {}, hiddenApps: [{ id: "spotify", name: "Spotify" }],
        animOpen: "popin", animClose: "popin", animSpaces: "slide", animWindowPace: 1, animSpacePace: 1, animOff: [], iconStyle: "dots", appLooks: {},
        dockSize: 44, dockHide: "room", dockHideFree: "room", dockStay: 0.5, dockGrow: true, dockOthers: true, dockPreviews: true, dockCount: true, dockFetch: true, dockCarry: true, dockClick: "minimize", dockMiddle: "new", dockHere: false,
        drivesOpen: true, place: null, monitors: [], colors: {},
        idleKeys: 0.5, idleDim: 4, idleLock: 8, idleOff: 9, idleSleep: 20, lid: "sleep", powerKey: "off", onBattery: "", onPower: "",
        nightOn: true, nightMode: "times", nightFrom: "19:00", nightTo: "06:30", nightWarmth: 5000, nightDay: 6500, nightFade: 0,
        soundNotice: false, soundVolume: false, soundPlug: false, soundStep: 5, soundMost: 100, talkKey: "",
        powerSplit: false, acDim: 10, acLock: 15, acOff: 20, acSleep: 0, lowWarn: 20, lowAt: 5, lowDo: "none", pauseMusic: true,
        leaveAsk: true, restoreApps: false, keepClips: true, askRecord: false, gameAuto: true, saveEffects: true, remind: 10, vaultIdle: 0,
        clock24: true, weekStart: -1, filter: ""
    })
    property var saved: ({})
    // Your order of the icons, with those that are new since you made it
    // Which pieces of the top bar are in which notch. Before you arrange them, it follows the older settings.
    readonly property var barKinds: ["workspaces", "title", "music", "date", "clock", "notices", "weather", "processor", "record", ...standard.barOrder]
    readonly property var sides: {
        const s = now.barSides, only = list => (Array.isArray(list) ? list : []).filter(k => barKinds.includes(k));
        if (s) return { left: only(s.left), middle: only(s.middle), right: only(s.right) };
        return { left: ["workspaces", ...(now.barTitle ? ["title"] : [])], middle: [...(now.barMusic ? ["music"] : []), ...(now.barDate ? ["date"] : []), "clock", "notices"], right: barOrder.filter(k => !now.barHide.includes(k)) };
    }
    readonly property var barOrder: [...now.barOrder.filter(n => standard.barOrder.includes(n)), ...standard.barOrder.filter(n => !now.barOrder.includes(n))]
    readonly property var now: Object.assign({}, standard, saved)

    function set(name: string, value: var): void { change({ [name]: value }); }
    function reset(names: var): void { const what = {}; for (const n of names) what[n] = standard[n]; change(what); }
    function changed(names: var): bool { return (names ?? []).some(n => n in saved); }
    // A rule for one app: what isn't in `what` stays as it was.
    property string ruleOf: ""       // the app whose rule is open
    function rule(app: string, name: string, what: var): void {
        const old = now.rules.find(r => r.app === app) ?? { app, name };
        const next = Object.assign({}, old, what);
        for (const k of Object.keys(next)) if (!next[k]) delete next[k];
        set("rules", [...now.rules.filter(r => r.app !== app), ...(Object.keys(next).length > 2 || what.keep ? [next] : [])]);
    }
    // "padNatural" as words: "Touchpad natural"
    function title(name: string): string {
        const whole = ({ depth: "Surface contrast", round: "Panel corners", roundButtons: "Button corners", roundRows: "List corners", roundPictures: "Picture corners", shellFont: "Interface font", deskFill: "Desktop widgets, background", presetParts: "Parts of a preset", animOff: "Animations turned off", iconStyle: "App icons", appLooks: "Colors of apps", appsHidden: "Hidden apps", rgb: "RGB lights", palette: "Color set", ground: "Background", ink: "Text color", tint: "Accent color", place: "Location", idleOff: "Idle screen off", idleKeys: "Idle keyboard light off", spaceLayouts: "Layout of each workspace", acOff: "Plugged in, screen off", colors: "Display profiles", monitors: "Displays", dockHere: "Dock, current workspace only", barAway: "Top bar, auto-hide", barAwayFree: "Top bar, auto-hide when floating", barStay: "Top bar, auto-hide delay", dockStay: "Dock, auto-hide delay", dockHide: "Dock, auto-hide", dockHideFree: "Dock, auto-hide when floating", gapIn: "Inner gaps", gapOut: "Outer gaps", keepClips: "Clipboard history",
            fade: "Inactive opacity", follow: "Focus", layout: "Tiling layout", rules: "Window rules", remind: "Calendar reminder", pace: "Animation speed", askRecord: "Ask before screen recording", spaceSay: "Show workspace name", gameAuto: "Automatic game mode", vaultIdle: "Encrypted folders, auto-lock", powerSplit: "Separate settings when plugged in", devices: "Per-device settings", powerKey: "Power button", lid: "Lid close", onBattery: "Power mode on battery", onPower: "Power mode when plugged in", lowWarn: "Low battery warning", lowAt: "Critical level", lowDo: "At critical level", leaveAsk: "Confirm logout", restoreApps: "Restore previous session", filter: "Color filter", clock24: "24-hour clock", weekStart: "First day of week", talkKey: "Push to talk", alarms: "Alarms", snap: "Magnetic edges", edges: "Resize by border", edgeSnap: "Snap to screen edges" })[name];
        if (whole) return whole;
        const start = { pad: "Touchpad", tb: "Title bar", bar: "Top bar", ac: "Plugged in", idle: "Idle", wall: "Wallpaper", desk: "Desktop widgets,", anim: "Animation", dock: "Dock", night: "Night light", space: "Workspace", sound: "Sound", notice: "Notification", quiet: "Do not disturb," }, m = /^([a-z]+)([A-Z].*)$/.exec(name);
        return m && start[m[1]] ? start[m[1]] + m[2].replace(/([A-Z0-9]+)/g, " $1").toLowerCase() : name.replace(/([A-Z0-9]+)/g, " $1").toLowerCase().replace(/^./, c => c.toUpperCase());
    }
    // After loading a backup: everything is written and applied again.
    function reread(): void { Quickshell.execDetached(["systemctl", "--user", "restart", "quickshell"]); }
    // Each of these writes a file for a program that isn't this shell, and has it read again.
    readonly property var writers: [
        { of: n => Compositor.owns(n), run: () => Compositor.write() },
        { of: n => n.startsWith("idle") || /^ac[A-Z]/.test(n) || n === "powerSplit" || n === "pauseMusic", run: () => Idle.write() },
        { of: n => n.startsWith("night") || n === "place", run: () => Night.write() },
        { of: n => n === "keepClips", run: () => Clips.listen() },
        { of: n => n === "cursor" || n === "cursorSize", run: () => Compositor.cursor() },
        { of: n => ["ground", "ink", "tint", "fillOn", "appLooks"].includes(n), run: () => paint.restart() }
    ]
    // Several at once. What is the same as the standard isn't kept, so it follows the dotfiles again.
    function change(what: var): void {
        const names = Object.keys(what).filter(n => n in standard && JSON.stringify(now[n]) !== JSON.stringify(what[n]));
        if (!names.length) return;
        const next = Object.assign({}, saved);
        for (const n of names) if (JSON.stringify(what[n]) === JSON.stringify(standard[n])) delete next[n]; else next[n] = what[n];
        saved = next;
        keep.restart();
        for (const w of writers) if (names.some(w.of)) w.run();
    }
    // Written once a slider rests, and not for each of its steps. What theme/apply reads has to be there before `paint`.
    Timer { id: keep; interval: 150; onTriggered: root.store() }
    property string mine: ""         // what this wrote
    function store(): void {
        // One with a mistake isn't lost: it goes aside, as settings.broken.json.
        if (broken) Quickshell.execDetached(["sh", "-c", 'printf %s "$2" > "$1/settings.broken.json"', "aside", home + "/.config/desktop", file.text()]);
        broken = "";
        mine = JSON.stringify(saved, null, 2) + "\n";
        file.setText(mine);
        good.setText(mine);
    }
    function pick(names: var, from: var): var { const out = {}; for (const n of names) out[n] = from[n]; return out; }
    // The colors of everything that isn't this shell: GTK and KDE apps, and the terminal.
    Timer { id: paint; interval: 400; onTriggered: Quickshell.execDetached(["sh", "-c", 'd=$(readlink -f ~/.config/quickshell)/..; "$d/theme/apply"; exec "$d/bin/on-event" colors "$@"', "paint", now.ground, now.ink, now.tint]) }

    // The time, the way you read it.
    function clock(date: var): string { return now.clock24 ? Qt.formatDateTime(date, "HH:mm") : (date.getHours() + 11) % 12 + 1 + ":" + Qt.formatDateTime(date, "mm"); }

    FileView {
        id: file
        path: root.home + "/.config/desktop/settings.json"
        printErrors: false
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.load()
    }
    // The last one that could be read
    FileView { id: good; path: Quickshell.statePath("settings.json"); printErrors: false; blockLoading: true }
    // After a backup was loaded, or these dotfiles changed how they write them, the files are behind.
    Component.onCompleted: { load(); Qt.callLater(() => { if (!broken && Compositor.behind()) for (const w of writers) w.run(); }); }
    // One that can't be read is left alone, and the last good one is used. Changed by hand, it counts as soon as you save it.
    property string broken: ""       // what is wrong with it
    property bool known: false       // it was read once
    function sound(text: string): var {
        const all = JSON.parse(text), kept = {}, kind = v => Array.isArray(v) ? "list" : v === null ? "object" : typeof v;
        for (const k of Object.keys(all && typeof all === "object" && !Array.isArray(all) ? all : {})) if (k in standard && kind(all[k]) === kind(standard[k])) kept[k] = all[k];
        return kept;
    }
    function edit(): void { if (!file.text()) store(); Launch.file(file.path); }
    function load(): void {
        const text = file.text();
        if (!text.trim() || known && text === mine) return;
        const was = saved, first = !known;
        known = true;
        try {
            saved = sound(text);
            broken = "";
            if (good.text() !== text) good.setText(text);
        } catch (e) {
            broken = e.message;
            console.warn("Can't read settings.json:", e.message);
            if (first) try { saved = sound(good.text()); } catch (e) {}
            Qt.callLater(() => Ui.show({ kind: "words", icon: Icons.cog, text: "Settings file has an error, last working settings used", alert: true, choice: "Edit", run: () => root.edit() }, 9000));
        }
        if (first) return;
        const names = [...new Set([...Object.keys(was), ...Object.keys(saved)])].filter(n => JSON.stringify(was[n]) !== JSON.stringify(saved[n]));
        for (const w of writers) if (names.some(w.of)) w.run();
    }
}
